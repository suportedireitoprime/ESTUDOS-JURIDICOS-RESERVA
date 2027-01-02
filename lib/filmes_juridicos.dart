// Filmes Juridicos: catalogo de filmes, series e documentarios
// juridicos no estilo de aplicativo de acompanhamento (descobrir,
// quero ver, assistindo, ja vi, favoritos e progresso), sem copiar
// codigo nem assets do aplicativo de referencia analisado.
// Catalogo: tabela tematica_juridica_obras do Supabase Estudos,
// alimentada pela API gratuita TMDB no APP.PRIME (poster, backdrop,
// nota, elenco, onde assistir e trailer). Sem chave no preview ou
// sem rede, usa o cache da Tematica e uma reserva curada embutida.
// Reproducao legal: trailer no YouTube e servicos onde assistir,
// nunca fonte pirata.
import 'registro_erros.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data' show Uint8List;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'design_vacatio.dart'
    show BrilhoAmbiente, DesignVacatioTokens, corPrincipalVacatio;
import 'filmes_capas.dart';
import 'motion_navegacao_estudos.dart';

export 'filmes_capas.dart';
import 'metricas_supabase.dart';
import 'paginacao_postgrest.dart';
import 'zoom_entrada_capa.dart';
import 'rolagem_fluida.dart' show cacheCarrosselEstudos, fisicaCarrosselEstudos;

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0xFF2A2A30);
const _muted = Color(0xFFA1A1AA);
const _vermelho = Color(0xFFE61942);
const _dourado = Color(0xFFF59E0B);

String _txt(Object? v) => v?.toString().trim() ?? '';

/// O banco pode guardar so o caminho do TMDB, por exemplo
/// /abc.jpg, ou repetir o host dentro do caminho. Sem normalizar,
/// Image.network falha e a tela cai na capa desenhada mesmo com
/// poster real cadastrado.
String normalizarImagemFilme(Object? valor, {bool backdrop = false}) {
  var url = _txt(valor);
  if (url.isEmpty) return '';
  final repetido = url.lastIndexOf('image.tmdb.org/');
  if (repetido > 0) url = 'https://${url.substring(repetido)}';
  if (url.startsWith('//')) return 'https:$url';
  if (url.startsWith('/')) {
    return 'https://image.tmdb.org/t/p/${backdrop ? 'w780' : 'w342'}$url';
  }
  return url;
}


/// Provider unico da capa: precache e card usam exatamente a
/// mesma chave de cache, entao a capa precarregada entra no card
/// sem baixar nem decodificar de novo.
ImageProvider providerPosterFilmeJuridico(String url) => ResizeImage(
      NetworkImage(urlPosterFilmeInstantanea(url)),
      width: larguraCachePosterFilmeJuridico,
    );

List<String> _listaNomesApi(Object? v) {
  if (v is! List) return const [];
  final out=<String>[];
  for(final e in v){ final n=e is Map?_txt(e['nome']??e['name']??e['title']??e['titulo']):_txt(e); if(n.isNotEmpty&&!out.contains(n))out.add(n); }
  return out;
}
List<String> _lista(Object? v) =>
    v is List ? v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() : [];

String _urlSeguraFilme(Object? valor) {
  var url = _txt(valor);
  if (url.startsWith('//')) url = 'https:$url';
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasAuthority) return '';
  if (uri.scheme != 'https' && uri.scheme != 'http') return '';
  return uri.toString();
}

/// Uma opcao real de onde assistir no Brasil. O tipo separa o que
/// esta incluido na assinatura do que e gratis, com anuncios,
/// aluguel ou compra. A URL direta vem do catalogo quando existe.
class ServicoStreamingFilme {
  const ServicoStreamingFilme({
    required this.nome,
    this.tipo = 'assinatura',
    this.logo = '',
    this.url = '',
    this.androidUrl = '',
    this.iosUrl = '',
  });

  final String nome;
  final String tipo;
  final String logo;
  final String url;
  final String androidUrl;
  final String iosUrl;

  String get rotuloTipo => switch (tipo) {
        'gratis' => 'Grátis',
        'anuncios' => 'Grátis com anúncios',
        'aluguel' => 'Alugar',
        'compra' => 'Comprar',
        _ => 'Incluído na assinatura',
      };

  bool get temLinkDireto =>
      url.isNotEmpty || androidUrl.isNotEmpty || iosUrl.isNotEmpty;

  String linkPara(String titulo, {String linkGeral = ''}) {
    if (url.isNotEmpty) return url;
    final busca = linkBuscaServicoStreamingFilme(nome, titulo);
    if (busca.isNotEmpty) return busca;
    if (linkGeral.isNotEmpty) return linkGeral;
    return linkProcurarOndeAssistirFilme(titulo);
  }

  Map<String, dynamic> toJson() => {
        'nome': nome,
        'tipo': tipo,
        if (logo.isNotEmpty) 'logo_url': logo,
        if (url.isNotEmpty) 'url': url,
        if (androidUrl.isNotEmpty) 'android_url': androidUrl,
        if (iosUrl.isNotEmpty) 'ios_url': iosUrl,
      };
}

String linkProcurarOndeAssistirFilme(String titulo) =>
    'https://br.justwatch.com/br/busca?q=${Uri.encodeQueryComponent(titulo.trim())}';

/// Sem URL direta no banco, o toque abre a busca oficial do proprio
/// servico ja com o titulo. Servico desconhecido cai na busca de
/// disponibilidade, nunca em fonte pirata nem em link inventado da obra.
String linkBuscaServicoStreamingFilme(String servico, String titulo) {
  final nome = servico.toLowerCase();
  final q = Uri.encodeQueryComponent(titulo.trim());
  if (nome.contains('netflix')) return 'https://www.netflix.com/search?q=$q';
  if (nome.contains('prime video') || nome.contains('amazon')) {
    return 'https://www.primevideo.com/search?phrase=$q';
  }
  if (nome.contains('disney') || nome.contains('star+')) {
    return 'https://www.disneyplus.com/search?q=$q';
  }
  if (nome == 'max' || nome.contains('hbo')) {
    return 'https://www.max.com/search?q=$q';
  }
  if (nome.contains('globoplay')) {
    return 'https://globoplay.globo.com/busca/?q=$q';
  }
  if (nome.contains('apple')) {
    return 'https://tv.apple.com/br/search?term=$q';
  }
  if (nome.contains('youtube')) {
    return 'https://www.youtube.com/results?search_query=$q';
  }
  if (nome.contains('google play')) {
    return 'https://play.google.com/store/search?q=$q&c=movies';
  }
  if (nome.contains('paramount')) {
    return 'https://www.paramountplus.com/br/search/?q=$q';
  }
  if (nome.contains('mubi')) {
    return 'https://mubi.com/pt/search/films?query=$q';
  }
  if (nome.contains('looke')) return 'https://www.looke.com.br/search?q=$q';
  return '';
}

List<ServicoStreamingFilme> _servicosStreamingFilme(Map<String, dynamic> j) {
  const categorias = <String, String>{
    'flatrate': 'assinatura',
    'assinatura': 'assinatura',
    'streaming': 'assinatura',
    'incluido': 'assinatura',
    'free': 'gratis',
    'gratis': 'gratis',
    'ads': 'anuncios',
    'anuncios': 'anuncios',
    'rent': 'aluguel',
    'aluguel': 'aluguel',
    'buy': 'compra',
    'compra': 'compra',
  };
  final resultado = <ServicoStreamingFilme>[];
  final vistos = <String>{};

  void adicionar(Object? item, String tipoPadrao) {
    late final ServicoStreamingFilme servico;
    if (item is Map) {
      final nome = _txt(item['nome'] ?? item['provider_name'] ?? item['name']);
      if (nome.isEmpty) return;
      final tipoBruto = _txt(item['tipo'] ?? item['type']).toLowerCase();
      servico = ServicoStreamingFilme(
        nome: nome,
        tipo: categorias[tipoBruto] ?? tipoPadrao,
        logo: normalizarImagemFilme(
                item['logo_url'] ?? item['logo_path'] ?? item['logo'])
            .replaceFirst(RegExp(r'/t/p/w\d+/'), '/t/p/w185/'),
        url: _urlSeguraFilme(
            item['url'] ?? item['link'] ?? item['deep_link'] ?? item['href'] ??
                item['web_url']),
        androidUrl: _urlSeguraFilme(item['android_url']),
        iosUrl: _urlSeguraFilme(item['ios_url']),
      );
    } else {
      final nome = _txt(item);
      if (nome.isEmpty) return;
      servico = ServicoStreamingFilme(nome: nome, tipo: tipoPadrao);
    }
    final chave = '${servico.nome.toLowerCase()}|${servico.tipo}';
    if (vistos.add(chave)) resultado.add(servico);
  }

  void lerFonte(Object? fonte) {
    if (fonte is List) {
      for (final item in fonte) {
        adicionar(item, 'assinatura');
      }
    } else if (fonte is Map) {
      for (final entrada in fonte.entries) {
        final tipo = categorias[_txt(entrada.key).toLowerCase()];
        if (tipo == null || entrada.value is! List) continue;
        for (final item in entrada.value as List) {
          adicionar(item, tipo);
        }
      }
    }
  }

  lerFonte(j['providers']);
  lerFonte(j['providers_json']);
  lerFonte(j['onde_assistir']);
  // A sincronizacao Watchmode grava onde_assistir_json. Sem ler
  // este nome, o streaming existia no banco e a tela dizia que a
  // disponibilidade nao estava confirmada, print de Mason.
  lerFonte(j['onde_assistir_json']);
  lerFonte(j['streaming']);
  lerFonte(j['servicos']);
  const prioridade = {
    'assinatura': 0,
    'gratis': 1,
    'anuncios': 2,
    'aluguel': 3,
    'compra': 4,
  };
  resultado.sort((a, b) {
    final porTipo = (prioridade[a.tipo] ?? 9).compareTo(prioridade[b.tipo] ?? 9);
    return porTipo != 0 ? porTipo : a.nome.compareTo(b.nome);
  });
  return resultado;
}

String _linkGeralOndeAssistirFilme(Map<String, dynamic> j) {
  for (final chave in [
    'onde_assistir_url',
    'providers_link',
    'watch_url',
    'link_assistir',
    'justwatch_url',
  ]) {
    final url = _urlSeguraFilme(j[chave]);
    if (url.isNotEmpty) return url;
  }
  final providers = j['providers'];
  if (providers is Map) {
    for (final chave in ['link', 'url', 'justwatch_url']) {
      final url = _urlSeguraFilme(providers[chave]);
      if (url.isNotEmpty) return url;
    }
  }
  return '';
}

enum StatusFilme { nenhum, quero, assistindo, visto }

extension StatusFilmeRotulo on StatusFilme {
  String get rotulo => switch (this) {
        StatusFilme.nenhum => 'Sem marca',
        StatusFilme.quero => 'Quero ver',
        StatusFilme.assistindo => 'Assistindo',
        StatusFilme.visto => 'Já vi',
      };
  IconData get icone => switch (this) {
        StatusFilme.nenhum => Icons.bookmark_border,
        StatusFilme.quero => Icons.bookmark_outline,
        StatusFilme.assistindo => Icons.play_circle_outline,
        StatusFilme.visto => Icons.check_circle_outline,
      };
}

/// Ator ou atriz com personagem e foto, do elenco_json da
/// sincronizacao Watchmode ou do elenco canonico do catalogo.
class AtorFilme {
  const AtorFilme({required this.nome, this.personagem = '', this.foto = ''});
  final String nome, personagem, foto;
  Map<String, dynamic> toJson() => {
        'nome': nome,
        if (personagem.isNotEmpty) 'personagem': personagem,
        if (foto.isNotEmpty) 'foto_url': foto,
      };
}

List<AtorFilme> _elencoDetalhadoFilme(Map<String, dynamic> j) {
  final fonte = j['elenco_json'] is List && (j['elenco_json'] as List).isNotEmpty
      ? j['elenco_json']
      : j['elenco'];
  if (fonte is! List) return const [];
  final resultado = <AtorFilme>[];
  final vistos = <String>{};
  for (final e in fonte) {
    late final AtorFilme ator;
    if (e is Map) {
      final tipo = _txt(e['tipo'] ?? e['type']).toLowerCase();
      if (tipo == 'crew' || tipo == 'equipe') continue;
      var personagem = _txt(e['personagem'] ?? e['character'] ?? e['papel'] ?? e['role']);
      if (const {'actor', 'actress', 'cast', 'elenco'}.contains(personagem.toLowerCase())) {
        personagem = '';
      }
      ator = AtorFilme(
        nome: _txt(e['nome'] ?? e['name'] ?? e['full_name']),
        personagem: personagem,
        foto: normalizarImagemFilme(
                e['foto_url'] ?? e['headshot_url'] ?? e['profile_path'] ?? e['foto'])
            .replaceFirst('/t/p/w500/', '/t/p/w185/'),
      );
    } else {
      final partes = _txt(e).split('·');
      ator = AtorFilme(
        nome: partes.first.trim(),
        personagem: partes.length > 1 ? partes.sublist(1).join('·').trim() : '',
      );
    }
    if (ator.nome.isEmpty || !vistos.add(ator.nome.toLowerCase())) continue;
    resultado.add(ator);
  }
  return resultado;
}

class ObraFilme {
  const ObraFilme({
    required this.id,
    required this.tipo,
    required this.titulo,
    this.original = '',
    this.sinopse = '',
    this.ano = '',
    this.nota = 0,
    this.duracaoMin = 0,
    this.poster = '',
    this.backdrop = '',
    this.trailer = '',
    this.generos = const [],
    this.categorias = const [],
    this.porque = '',
    this.elenco = const [],
    this.elencoDetalhado = const [],
    this.providers = const [],
    this.ondeAssistirUrl = '',
    this.providersAtualizadoEm = '',
    this.beneficios = const [],
    this.temasEstudo = const [],
    this.diretor = '',
    this.classificacao = '',
    this.temporadas = 0,
    this.episodios = 0,
    this.notaCritica = 0,
    this.dataLancamento = '',
    this.redes = const [],
    this.semelhantes = const [],
    this.premios = const [],
  });
  final String id, tipo, titulo, original, sinopse, ano, poster, backdrop;
  final String trailer, porque, ondeAssistirUrl, providersAtualizadoEm;
  final double nota;
  final int duracaoMin;
  final List<String> generos, categorias, elenco;
  final List<AtorFilme> elencoDetalhado;
  final List<ServicoStreamingFilme> providers;
  final List<String> beneficios, temasEstudo, redes, semelhantes, premios;
  final String diretor, classificacao, dataLancamento;
  final int temporadas, episodios;
  final double notaCritica;

  bool get ehSerie => tipo == 'tv';
  bool get ehDoc => categorias.contains('Documentário');
  String get tipoRotulo => ehDoc ? 'Documentário' : (ehSerie ? 'Série' : 'Filme');
  String get duracao {
    if (duracaoMin <= 0) return '';
    final h = duracaoMin ~/ 60, m = duracaoMin % 60;
    return h > 0 ? '${h}h ${m}min' : '${m}min';
  }

  ObraFilme copyWith({
    String? poster,
    String? backdrop,
    String? sinopse,
    String? trailer,
    String? porque,
    List<String>? elenco,
    List<AtorFilme>? elencoDetalhado,
    List<ServicoStreamingFilme>? providers,
    String? ondeAssistirUrl,
    String? providersAtualizadoEm,
    List<String>? beneficios,
    List<String>? temasEstudo,
    String? diretor,
    String? classificacao,
    int? temporadas,
    int? episodios,
    double? notaCritica,
    String? dataLancamento,
    List<String>? redes,
    List<String>? semelhantes,
    List<String>? premios,
  }) =>
      ObraFilme(
        id: id,
        tipo: tipo,
        titulo: titulo,
        original: original,
        sinopse: sinopse ?? this.sinopse,
        ano: ano,
        nota: nota,
        duracaoMin: duracaoMin,
        poster: poster ?? this.poster,
        backdrop: backdrop ?? this.backdrop,
        trailer: trailer ?? this.trailer,
        generos: generos,
        categorias: categorias,
        porque: porque ?? this.porque,
        elenco: elenco ?? this.elenco,
        elencoDetalhado: elencoDetalhado ?? this.elencoDetalhado,
        providers: providers ?? this.providers,
        ondeAssistirUrl: ondeAssistirUrl ?? this.ondeAssistirUrl,
        providersAtualizadoEm:
            providersAtualizadoEm ?? this.providersAtualizadoEm,
        beneficios: beneficios ?? this.beneficios,
        temasEstudo: temasEstudo ?? this.temasEstudo,
        diretor: diretor ?? this.diretor,
        classificacao: classificacao ?? this.classificacao,
        temporadas: temporadas ?? this.temporadas,
        episodios: episodios ?? this.episodios,
        notaCritica: notaCritica ?? this.notaCritica,
        dataLancamento: dataLancamento ?? this.dataLancamento,
        redes: redes ?? this.redes,
        semelhantes: semelhantes ?? this.semelhantes,
        premios: premios ?? this.premios,
      );

  factory ObraFilme.fromJson(Map<String, dynamic> j) {
    final api = j['detalhes_api_json'] is Map
        ? Map<String, dynamic>.from(j['detalhes_api_json'] as Map)
        : const <String, dynamic>{};
    return ObraFilme(
      id: _txt(j['id']),
      tipo: _txt(j['tipo']).isEmpty ? 'movie' : _txt(j['tipo']),
      titulo: _txt(j['titulo']),
      original: _txt(j['titulo_original']),
      sinopse: _txt(j['sinopse']),
      ano: _txt(j['ano']),
      nota: (j['nota'] as num?)?.toDouble() ?? 0,
      duracaoMin: (j['duracao_min'] as num?)?.toInt() ??
          int.tryParse(_txt(j['duracao_min'])) ??
          0,
      poster: normalizarImagemFilme(j['poster_url']),
      backdrop: normalizarImagemFilme(j['backdrop_url'], backdrop: true),
      trailer: _txt(j['trailer_youtube_id']),
      generos: _lista(j['generos']),
      categorias: _lista(j['categorias_juridicas']),
      porque: _txt(j['porque_assistir'] ?? j['por_que_assistir']),
      beneficios: _listaNomesApi(j['beneficios_estudante'] ?? j['beneficios']),
      temasEstudo: _listaNomesApi(j['temas_estudo'] ?? j['temas']),
      diretor: _txt(j['diretor'] ?? api['diretor']),
      classificacao: _txt(j['classificacao_indicativa'] ?? api['classificacao']),
      temporadas: (j['temporadas'] as num?)?.toInt() ?? (api['temporadas'] as num?)?.toInt() ?? 0,
      episodios: (j['episodios'] as num?)?.toInt() ?? (api['episodios'] as num?)?.toInt() ?? 0,
      notaCritica: (api['nota_critica'] as num?)?.toDouble() ?? 0,
      dataLancamento: _txt(api['data_lancamento']),
      redes: _listaNomesApi(api['redes']),
      semelhantes: _listaNomesApi(api['semelhantes']),
      premios: _listaNomesApi(api['premios']),
      elenco: _elencoDetalhadoFilme(j)
          .map((a) => a.personagem.isEmpty ? a.nome : '${a.nome} · ${a.personagem}')
          .toList(),
      elencoDetalhado: _elencoDetalhadoFilme(j),
      providers: _servicosStreamingFilme(j),
      ondeAssistirUrl: _linkGeralOndeAssistirFilme(j),
      providersAtualizadoEm: _txt(j['providers_atualizado_em'] ??
          j['onde_assistir_atualizado_em'] ??
          j['watchmode_atualizado_em'] ??
          j['providers_updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo,
        'titulo': titulo,
        'titulo_original': original,
        'sinopse': sinopse,
        'ano': ano,
        'nota': nota,
        'duracao_min': duracaoMin,
        'poster_url': poster,
        'backdrop_url': backdrop,
        'trailer_youtube_id': trailer,
        'generos': generos,
        'categorias_juridicas': categorias,
        'porque_assistir': porque,
        'elenco': elenco,
        'elenco_json': elencoDetalhado.map((a) => a.toJson()).toList(),
        'providers': providers.map((e) => e.toJson()).toList(),
        'onde_assistir_url': ondeAssistirUrl,
        'providers_atualizado_em': providersAtualizadoEm,
        'beneficios_estudante': beneficios,
        'temas_estudo': temasEstudo,
        'diretor': diretor,
        'classificacao_indicativa': classificacao,
        'temporadas': temporadas,
        'episodios': episodios,
        'detalhes_api_json': {
          'nota_critica': notaCritica,
          'data_lancamento': dataLancamento,
          'redes': redes,
          'semelhantes': semelhantes,
          'premios': premios,
        },
      };
}

/// Reserva curada para o preview sem chave nunca abrir vazio.
/// Cada obra tem o poster real do TMDB, o mesmo metodo do banco:
/// capa vertical no card e imagem maior no painel e no detalhe.
const reservaFilmesJuridicos = <ObraFilme>[
  ObraFilme(id: 'reserva-12-homens', tipo: 'movie', titulo: '12 Homens e uma Sentença', ano: '1957', nota: 8.5, poster: 'https://image.tmdb.org/t/p/w500/hKEWugvbTwi1Dt6NFbXi2ZZI2uK.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/hKEWugvbTwi1Dt6NFbXi2ZZI2uK.jpg', categorias: ['Tribunal do Júri'], porque: 'Dúvida razoável e argumentação no júri.'),
  ObraFilme(id: 'reserva-questao-honra', tipo: 'movie', titulo: 'Questão de Honra', ano: '1992', nota: 7.7, poster: 'https://image.tmdb.org/t/p/w500/rLOk4z9zL1tTukIYV56P94aZXKk.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/rLOk4z9zL1tTukIYV56P94aZXKk.jpg', categorias: ['Direito Militar'], porque: 'Interrogatório, hierarquia e prova.'),
  ObraFilme(id: 'reserva-erin', tipo: 'movie', titulo: 'Erin Brockovich', ano: '2000', nota: 7.5, poster: 'https://image.tmdb.org/t/p/w500/eMs20iUQyZVs05Ck7Q0LNnRsstr.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/eMs20iUQyZVs05Ck7Q0LNnRsstr.jpg', categorias: ['Direito Ambiental'], porque: 'Investigação e ação coletiva.'),
  ObraFilme(id: 'reserva-nuremberg', tipo: 'movie', titulo: 'Julgamento em Nuremberg', ano: '1961', nota: 8.2, poster: 'https://image.tmdb.org/t/p/w500/b6vYatvui1EXeFYfpDX4rcbueuP.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/b6vYatvui1EXeFYfpDX4rcbueuP.jpg', categorias: ['Direitos Humanos'], porque: 'Responsabilidade de juízes e Estado.'),
  ObraFilme(id: 'reserva-saul', tipo: 'tv', titulo: 'Better Call Saul', ano: '2015', nota: 8.7, poster: 'https://image.tmdb.org/t/p/w500/fC2HDm5t0kHl7mTm7jxMR31b7by.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/fC2HDm5t0kHl7mTm7jxMR31b7by.jpg', categorias: ['Advocacia'], porque: 'Ética, captação e queda de um advogado.'),
  ObraFilme(id: 'reserva-suits', tipo: 'tv', titulo: 'Suits', ano: '2011', nota: 8.2, poster: 'https://image.tmdb.org/t/p/w500/rV15ooTsZrGyfHCwY1VmU4wRNrL.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/rV15ooTsZrGyfHCwY1VmU4wRNrL.jpg', categorias: ['Advocacia'], porque: 'Negociação e estratégia em escritório.'),
  ObraFilme(id: 'reserva-poderoso', tipo: 'movie', titulo: 'O Poderoso Chefão', ano: '1972', nota: 8.7, poster: 'https://image.tmdb.org/t/p/w500/7AVzq5kRt6reBH4fJMi2tLivx9H.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/7AVzq5kRt6reBH4fJMi2tLivx9H.jpg', categorias: ['Crime Organizado'], porque: 'Poder, família e Estado paralelo.'),
  ObraFilme(id: 'reserva-advogado-diabo', tipo: 'movie', titulo: 'O Advogado do Diabo', ano: '1997', nota: 7.5, poster: 'https://image.tmdb.org/t/p/w500/g3qav44s4d26hGWYkaGUt6rGAtm.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/g3qav44s4d26hGWYkaGUt6rGAtm.jpg', categorias: ['Advocacia'], porque: 'Ambição e ética profissional.'),
  ObraFilme(id: 'reserva-filadelfia', tipo: 'movie', titulo: 'Filadélfia', ano: '1993', nota: 7.9, poster: 'https://image.tmdb.org/t/p/w500/jhWEZEcR639aNiNdGvIhjc8JLHP.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/jhWEZEcR639aNiNdGvIhjc8JLHP.jpg', categorias: ['Direitos Humanos'], porque: 'Discriminação e acesso à Justiça.'),
  ObraFilme(id: 'reserva-matar-passaro', tipo: 'movie', titulo: 'O Sol é para Todos', ano: '1962', nota: 8.3, poster: 'https://image.tmdb.org/t/p/w500/o5icF9TCe8Ld5bWy19rPwsNyLLv.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/o5icF9TCe8Ld5bWy19rPwsNyLLv.jpg', categorias: ['Tribunal do Júri'], porque: 'Defesa, preconceito e devido processo.'),
  ObraFilme(id: 'reserva-how-get-away', tipo: 'tv', titulo: 'How to Get Away with Murder', ano: '2014', nota: 7.7, poster: 'https://image.tmdb.org/t/p/w500/llEtOsaRoVoNN0dtsYenAvelNxX.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/llEtOsaRoVoNN0dtsYenAvelNxX.jpg', categorias: ['Direito Penal'], porque: 'Prova, defesa criminal e reviravoltas.'),
  ObraFilme(id: 'reserva-law-order', tipo: 'tv', titulo: 'Law & Order', ano: '1990', nota: 7.8, poster: 'https://image.tmdb.org/t/p/w500/jfzUd2PFv66J7cMnTMdUVu7dacE.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/jfzUd2PFv66J7cMnTMdUVu7dacE.jpg', categorias: ['Direito Penal'], porque: 'Investigação e acusação episódio a episódio.'),
  ObraFilme(id: 'reserva-veredito', tipo: 'movie', titulo: 'O Veredito', ano: '1982', nota: 7.7, poster: 'https://image.tmdb.org/t/p/w500/m3DdNJZfBcsTiFe0SwsLChWavrG.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/m3DdNJZfBcsTiFe0SwsLChWavrG.jpg', categorias: ['Responsabilidade Civil'], porque: 'Erro médico e reconstrução de um advogado.'),
  ObraFilme(id: 'reserva-rede-social', tipo: 'movie', titulo: 'A Rede Social', ano: '2010', nota: 7.4, poster: 'https://image.tmdb.org/t/p/w500/ArX2aYf4qlZJRw9ML2HqVOobkDS.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/ArX2aYf4qlZJRw9ML2HqVOobkDS.jpg', categorias: ['Direito Empresarial'], porque: 'Sociedade, contratos e propriedade intelectual.'),
  ObraFilme(id: 'reserva-grande-aposta', tipo: 'movie', titulo: 'A Grande Aposta', ano: '2015', nota: 7.4, poster: 'https://image.tmdb.org/t/p/w500/isuQWbJPbjybBEWdcCaBUPmU0XO.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/isuQWbJPbjybBEWdcCaBUPmU0XO.jpg', categorias: ['Direito Financeiro'], porque: 'Mercado, regulação e crise de 2008.'),
  ObraFilme(id: 'reserva-carandiru', tipo: 'movie', titulo: 'Carandiru', ano: '2003', nota: 7.6, poster: 'https://image.tmdb.org/t/p/w500/bkq8RsbCb7ugW0ZmsD8SYEvQWSp.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/bkq8RsbCb7ugW0ZmsD8SYEvQWSp.jpg', categorias: ['Sistema Prisional'], porque: 'Prisão brasileira e direitos do preso.'),
  ObraFilme(id: 'reserva-tropa', tipo: 'movie', titulo: 'Tropa de Elite', ano: '2007', nota: 8.0, poster: 'https://image.tmdb.org/t/p/w500/9why6lawCQ61LBH4mf6Qob7ifc5.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/9why6lawCQ61LBH4mf6Qob7ifc5.jpg', categorias: ['Segurança Pública'], porque: 'Polícia, corrupção e Estado.'),
  ObraFilme(id: 'reserva-central', tipo: 'movie', titulo: 'Central do Brasil', ano: '1998', nota: 8.2, poster: 'https://image.tmdb.org/t/p/w500/mxPuOyRJQbfopmXxHrY8d5lrMlK.jpg', backdrop: 'https://image.tmdb.org/t/p/w780/mxPuOyRJQbfopmXxHrY8d5lrMlK.jpg', categorias: ['Direitos Humanos'], porque: 'Brasil profundo, cartas e dignidade.'),
];

/// Beneficios curados para estudante, print de Mason em 2026-12-21:
/// porque curto nao bastava, detalhe precisa dizer ganho pratico.
const beneficiosTematicaJuridica = <String, (String, List<String>, List<String>)>{
  '12 Homens e uma Sentença': ('Um jurado obriga os outros onze a olhar a prova de novo, sem pressa e sem preconceito. Para quem estuda Direito, é uma aula viva de dúvida razoável, ônus da prova e argumentação: uma condenação não pode nascer de impressão, precisa resistir a perguntas sérias.', ['Treina argumentação e escuta antes de concluir', 'Mostra dúvida razoável funcionando na prática', 'Ajuda a separar fato, inferência e preconceito', 'Ótimo para revisar Tribunal do Júri e prova penal'], ['Tribunal do Júri', 'Dúvida razoável', 'Ônus da prova', 'Argumentação jurídica']),
  'Questão de Honra': ('Um advogado militar precisa provar que uma ordem ilegal, vinda de cima, causou a morte de um soldado. A obra mostra interrogatório, hierarquia, lealdade e o limite entre obedecer e cometer crime.', ['Mostra como construir prova contra autoridade', 'Treina leitura de depoimento e contradição', 'Ajuda em Direito Militar e Direito Penal', 'Ensina a sustentar tese sob pressão'], ['Direito Militar', 'Obediência hierárquica', 'Prova testemunhal', 'Interrogatório']),
  'Erin Brockovich': ('Uma assistente sem diploma de Direito investiga contaminação de água e junta centenas de famílias contra uma empresa poderosa. Mostra que caso grande começa com documento, visita, escuta e prova bem organizada.', ['Mostra investigação e coleta de prova', 'Ajuda em responsabilidade civil e ambiental', 'Ensina valor de ouvir cliente e comunidade', 'Mostra ação coletiva na prática'], ['Direito Ambiental', 'Responsabilidade civil', 'Ação coletiva', 'Prova documental']),
  'Julgamento em Nuremberg': ('Juízes que serviram a um regime criminoso são julgados depois da guerra. A pergunta central continua atual: obedecer à lei injusta protege quem participou da injustiça?', ['Fortalece Direitos Humanos e Direito Internacional', 'Mostra responsabilidade de agentes do Estado', 'Ajuda a pensar lei injusta e consciência', 'Treina argumentação moral com base jurídica'], ['Direitos Humanos', 'Direito Internacional', 'Responsabilidade do Estado', 'Justiça de transição']),
  'Better Call Saul': ('A queda lenta de Jimmy McGill mostra como pequenas concessões viram fraude, captação indevida e crime. É estudo de ética profissional sem discurso pronto, episódio após episódio.', ['Mostra ética da advocacia em situações reais', 'Ajuda a reconhecer conflito de interesse', 'Treina leitura de motivação e consequência', 'Ótimo para Estatuto da OAB e processo penal'], ['Ética profissional', 'Estatuto da OAB', 'Captação de clientela', 'Crime organizado']),
  'Suits': ('Negociação, estratégia e bastidores de um grande escritório, com o risco permanente de um segredo destruir carreiras. Ajuda a ver Direito Empresarial como jogo de prova, prazo, reputação e acordo.', ['Treina negociação e leitura de risco', 'Mostra contratos e disputas empresariais', 'Ajuda em ética e exercício ilegal da profissão', 'Ensina importância de preparação e documento'], ['Direito Empresarial', 'Negociação', 'Contratos', 'Ética profissional']),
  'O Poderoso Chefão': ('Uma família criminosa funciona como Estado paralelo, com regra, punição e lealdade próprias. Para o estudante, ajuda a entender crime organizado, poder informal e por que instituição fraca abre espaço para máfia.', ['Ajuda em crime organizado e Direito Penal', 'Mostra poder, corrupção e Estado paralelo', 'Treina análise de estrutura criminosa', 'Ótimo para sociologia jurídica'], ['Crime organizado', 'Corrupção', 'Estado e poder', 'Sociologia jurídica']),
  'O Advogado do Diabo': ('Um advogado talentoso troca ética por vitória, dinheiro e vaidade. A obra é um alerta direto para quem vai advogar: ganhar a qualquer custo pode custar cliente, família e a própria consciência.', ['Mostra limite ético da defesa', 'Ajuda em Estatuto da OAB e processo penal', 'Treina perceber manipulação e vaidade', 'Ensina que técnica sem ética vira risco'], ['Ética profissional', 'Defesa criminal', 'Estatuto da OAB', 'Responsabilidade do advogado']),
  'Filadélfia': ('Um advogado demitido por preconceito processa o escritório e precisa provar discriminação diante de um júri também cheio de preconceitos. É aula de igualdade, prova e coragem profissional.', ['Fortalece Direito Constitucional e igualdade', 'Mostra prova de discriminação no trabalho', 'Ajuda em Direito do Trabalho', 'Treina empatia e argumentação em júri'], ['Igualdade', 'Discriminação', 'Direito do Trabalho', 'Acesso à Justiça']),
  'O Sol é para Todos': ('Atticus Finch defende um homem negro acusado injustamente em uma cidade racista. Mostra devido processo, presunção de inocência e o dever de defender mesmo quando a multidão já condenou.', ['Ajuda em presunção de inocência', 'Mostra racismo e erro judiciário', 'Treina defesa técnica e humanidade', 'Ótimo para Tribunal do Júri'], ['Presunção de inocência', 'Devido processo legal', 'Tribunal do Júri', 'Direitos Humanos']),
  'How to Get Away with Murder': ('Uma professora de Direito Penal usa casos reais e segredos perigosos para ensinar defesa criminal. Mostra prova, estratégia e o preço de cruzar a linha entre defender e encobrir.', ['Treina raciocínio de defesa criminal', 'Mostra prova, álibi e contradição', 'Ajuda em processo penal', 'Alerta sobre ética e encobrimento'], ['Direito Penal', 'Processo Penal', 'Prova criminal', 'Ética profissional']),
  'Law & Order': ('Cada episódio separa investigação policial e acusação no tribunal. É uma forma rápida de ver inquérito, denúncia, prova, acordo e julgamento funcionando em sequência.', ['Mostra fluxo do processo penal', 'Ajuda a separar polícia, acusação e juiz', 'Treina leitura de caso e prova', 'Ótimo para revisar processo penal'], ['Processo Penal', 'Inquérito policial', 'Ministério Público', 'Julgamento']),
  'O Veredito': ('Um advogado em decadência enfrenta um caso de erro médico contra instituição poderosa. Mostra responsabilidade civil, prova pericial e reconstrução profissional sem romantizar a advocacia.', ['Ajuda em responsabilidade civil', 'Mostra prova pericial e erro médico', 'Treina persistência e preparação', 'Ensina peso de acordo contra julgamento'], ['Responsabilidade civil', 'Erro médico', 'Prova pericial', 'Indenização']),
  'A Rede Social': ('A criação do Facebook vira disputa por sociedade, ideia, contrato e dinheiro. Para estudante, é mapa prático de Direito Empresarial, propriedade intelectual e prova de autoria.', ['Ajuda em sociedade e contratos', 'Mostra propriedade intelectual na prática', 'Treina leitura de conflito entre sócios', 'Ensina valor de acordo escrito'], ['Direito Empresarial', 'Propriedade intelectual', 'Contratos', 'Sociedade']),
  'A Grande Aposta': ('Poucas pessoas enxergam a fraude do mercado imobiliário antes da crise de 2008. Mostra regulação fraca, incentivo perverso e como documento financeiro esconde risco.', ['Ajuda em Direito Financeiro e regulação', 'Mostra fraude e conflito de interesse', 'Treina leitura crítica de mercado', 'Ensina impacto social de crise econômica'], ['Direito Financeiro', 'Regulação', 'Fraude', 'Crise de 2008']),
  'Carandiru': ('A vida dentro do presídio e o massacre de 1992 mostram o sistema prisional brasileiro sem maquiagem. Ajuda a estudar direitos do preso, violência estatal e falência da pena.', ['Fortalece execução penal e Direitos Humanos', 'Mostra realidade prisional brasileira', 'Ajuda em responsabilidade do Estado', 'Treina olhar humano sem perder rigor'], ['Execução penal', 'Sistema prisional', 'Direitos Humanos', 'Responsabilidade do Estado']),
  'Tropa de Elite': ('Polícia, corrupção, tráfico e pressão política se misturam no Rio de Janeiro. A obra ajuda a discutir segurança pública, abuso de autoridade e limite da força do Estado.', ['Ajuda em Direito Penal e segurança pública', 'Mostra corrupção e abuso de autoridade', 'Treina debate sobre força policial', 'Ensina separar eficácia de legalidade'], ['Segurança pública', 'Abuso de autoridade', 'Corrupção', 'Direito Penal']),
  'Central do Brasil': ('Uma ex-professora que escreve cartas para analfabetos atravessa o Brasil com um menino em busca do pai. Mostra dignidade, acesso a direitos e o Brasil que não aparece no processo.', ['Fortalece Direitos Humanos e dignidade', 'Mostra acesso à Justiça fora do tribunal', 'Ajuda em Direito de Família e criança', 'Treina empatia com realidade brasileira'], ['Dignidade da pessoa humana', 'Direito de Família', 'Criança e adolescente', 'Acesso à Justiça']),
};

/// Sinopse em portugues das 18 obras, correcao de Mason em
/// 2026-12-21: a sinopse vinha em ingles da Watchmode e o
/// Filadelfia ainda dizia upcoming film. Curado manda sobre
/// o banco, igual ao porque assistir, e a sincronizacao
/// nunca mais grava sinopse em ingles por cima.
const sinopsesTematicaJuridica = <String, String>{
  "12 Homens e uma Sentença": "Depois de um julgamento por homicídio, doze jurados se reúnem para decidir se um jovem é culpado de matar o pai. Ao discutirem as provas, preconceitos, pressa e certezas fracas de cada um vêm à tona, e um único jurado obriga o grupo a olhar o caso de novo.",
  "Questão de Honra": "Um jovem advogado da Marinha, conhecido por fechar acordos, é designado para defender dois fuzileiros acusados de matar um colega. Ao lado de uma colega mais determinada, ele investiga a alegação de que os dois cumpriram uma ordem disciplinar não oficial, colocando a conduta dos oficiais superiores sob suspeita.",
  "Erin Brockovich": "Uma mãe de três filhos, em dificuldade financeira, consegue emprego em um escritório de advocacia e percebe registros médicos ligados a moradores de uma cidade vizinha. Ao investigar, ela descobre uma possível tentativa de uma grande empresa de esconder a contaminação que adoece a comunidade.",
  "Julgamento em Nuremberg": "Em 1947, quatro juízes alemães que serviram ao regime nazista são julgados por um tribunal militar por crimes contra a humanidade. O juiz presidente ouve testemunhas e provas enquanto acusação e defesa debatem até onde vai a responsabilidade de quem aplicou leis injustas.",
  "Better Call Saul": "Seis anos antes de conhecer Walter White, um advogado pequeno e endividado tenta sobreviver e encontrar seu lugar no mundo. Trabalhando ao lado de um homem que resolve problemas por fora da lei, ele começa a jornada que o transforma em advogado de criminosos.",
  "Suits": "Um jovem brilhante que abandonou a faculdade entra por acaso numa entrevista em um grande escritório de Nova York, fugindo de um negócio de drogas que deu errado. Um advogado experiente, cansado dos formados convencionais, aposta nele, e os dois formam uma dupla improvável no mundo jurídico.",
  "O Poderoso Chefão": "Uma poderosa família criminosa ítalo-americana atravessa lealdade, influência e conflito na Nova York do pós-guerra. Depois que o patriarca sobrevive a um atentado, o filho mais novo assume a proteção da família e é puxado para o mundo que sempre tentou evitar.",
  "O Advogado do Diabo": "Um advogado de defesa ambicioso da Flórida aceita um cargo prestigiado em um escritório de Nova York, onde o sucesso vem com apostas cada vez maiores. Conforme a carreira decola, ele começa a suspeitar que o chefe tem um plano muito mais sombrio.",
  "Filadélfia": "Um advogado demitido de um grande escritório por preconceito processa os antigos chefes e precisa provar a discriminação diante de um júri também cheio de preconceitos. Ao lado dele, um advogado inicialmente relutante aprende a enxergar o caso e a pessoa por trás do processo.",
  "O Sol é para Todos": "Numa pequena cidade do Alabama, duas crianças exploram a vizinhança e se perguntam sobre um vizinho recluso. O pai delas, advogado viúvo, assume a defesa de um homem negro acusado de um crime, expondo as crianças ao racismo e ao preconceito da cidade.",
  "How to Get Away with Murder": "Um grupo ambicioso de estudantes de Direito e a brilhante e misteriosa professora de defesa criminal se envolvem numa trama de assassinato que ameaça abalar a universidade e mudar a vida de todos.",
  "Law & Order": "Detetives investigam crimes graves, juntam provas e interrogam suspeitos até a prisão. Depois, a promotoria prepara o caso para o tribunal, e as duas equipes enfrentam perguntas difíceis sobre prova, responsabilidade e justiça em Nova York.",
  "O Veredito": "Um advogado em decadência recebe um caso de erro médico que parecia destinado a um acordo fora do tribunal. Ao preparar o processo, ele decide levar a questão ao júri, buscando responsabilizar os culpados e reconstruir a própria reputação.",
  "A Rede Social": "Um estudante e programador de Harvard desenvolve uma ideia que cresce e vira uma rede social global. Com o sucesso vêm riqueza e influência, mas também complicações pessoais e jurídicas, incluindo processos movidos por pessoas do passado dele.",
  "A Grande Aposta": "Enquanto o mercado imobiliário dos Estados Unidos caminha para o colapso de 2008, alguns poucos de fora do sistema enxergam os sinais de alerta e apostam contra ele. As apostas atraem outros investidores e revelam por dentro o sistema financeiro à beira da crise.",
  "Carandiru": "Um médico entra num presídio brasileiro superlotado para conduzir um programa de prevenção à AIDS e começa a ouvir as histórias dos presos. O dia a dia deles revela uma comunidade complexa, marcada por pobreza, crime, relações, humor, doença e tensão crescente atrás dos muros.",
  "Tropa de Elite": "Com o Rio se preparando para a visita do papa em 1997, um capitão de uma unidade policial de elite recebe a missão de reduzir o perigo dos traficantes numa favela próxima. No meio da operação, ele procura um sucessor, enquanto os recrutas enfrentam a pressão de policiar uma cidade violenta e complexa.",
  "Central do Brasil": "Uma ex-professora que escreve cartas para quem não sabe ler parte com um menino cuja mãe morreu em busca do pai que ele nunca conheceu. A viagem pelo Brasil aproxima os dois companheiros improváveis.",
};

/// Por que assistir completo, ordem de Mason em 2026-12-21:
/// texto longo por obra explicando por que um estudante de
/// Direito deveria ver, o que reparar e o que estudar depois.
/// A folha Ver tudo mostra este texto inteiro com beneficios,
/// temas, sinopse e onde assistir.
const porqueAssistirCompletoTematica = <String, String>{
  "12 Homens e uma Sentença": "Um jurado obriga os outros onze a olhar a prova de novo, sem pressa e sem preconceito. Para quem estuda Direito, é uma aula viva de dúvida razoável, ônus da prova e argumentação: uma condenação não pode nascer de impressão, precisa resistir a perguntas sérias. Repare como cada certeza inicial cai quando alguém pergunta de onde ela veio, como a testemunha é testada sem gritaria e como o grupo separa fato, inferência e antipatia pelo réu. É o filme para assistir antes de estudar Tribunal do Júri, prova penal e sustentação oral, porque mostra que convencer não é falar mais alto, é desmontar a dúvida ponto a ponto.",
  "Questão de Honra": "Um advogado militar precisa provar que uma ordem ilegal, vinda de cima, causou a morte de um soldado. A obra mostra interrogatório, hierarquia, lealdade e o limite entre obedecer e cometer crime. Para o estudante, o ganho está em ver como uma tese se constrói: primeiro o acordo fácil, depois a prova que não fecha, depois a pergunta certa na hora certa diante da testemunha mais poderosa da sala. Ajuda em Direito Militar, Direito Penal e processo, e ensina que autoridade não substitui prova, nem ordem de superior apaga responsabilidade.",
  "Erin Brockovich": "Uma assistente sem diploma de Direito investiga contaminação de água e junta centenas de famílias contra uma empresa poderosa. Mostra que caso grande começa com documento, visita, escuta e prova bem organizada. Para quem estuda, é a parte que a faculdade quase não mostra: ir até a pessoa, ouvir a história inteira, cruzar prontuário, endereço e data, e transformar sofrimento solto em prova que um juiz consegue ler. Fortalece responsabilidade civil, Direito Ambiental e ação coletiva, e ensina que confiança do cliente também é técnica de trabalho.",
  "Julgamento em Nuremberg": "Juízes que serviram a um regime criminoso são julgados depois da guerra. A pergunta central continua atual: obedecer à lei injusta protege quem participou da injustiça? Para o estudante de Direito, é o filme que obriga a pensar além do artigo decorado, porque coloca frente a frente legalidade, consciência, Direitos Humanos e responsabilidade do Estado. Repare nos argumentos da defesa, que são tecnicamente bons, e em como a acusação responde sem apelar só para emoção. Ajuda em Direito Internacional, justiça de transição e argumentação moral com base jurídica.",
  "Better Call Saul": "A queda lenta de Jimmy McGill mostra como pequenas concessões viram fraude, captação indevida e crime. É estudo de ética profissional sem discurso pronto, episódio após episódio. Para o estudante, vale porque ninguém acorda um dia decidindo virar criminoso: a série mostra a desculpa de cada passo, o cliente que não devia aceitar, o atalho que parece inofensivo e o preço que chega depois. Ajuda no Estatuto da OAB, em conflito de interesse e em processo penal, e treina o olhar para reconhecer o momento exato em que a linha foi cruzada.",
  "Suits": "Negociação, estratégia e bastidores de um grande escritório, com o risco permanente de um segredo destruir carreiras. Ajuda a ver Direito Empresarial como jogo de prova, prazo, reputação e acordo. Para o estudante, o valor está menos no glamour e mais no método: preparar a reunião, conhecer o documento do outro lado, saber o que não revelar e perceber quando o acordo vale mais que a vitória no tribunal. Também serve de alerta, porque o segredo da dupla é exercício ilegal da profissão, e a série mostra o custo de sustentar uma mentira profissional.",
  "O Poderoso Chefão": "Uma família criminosa funciona como Estado paralelo, com regra, punição e lealdade próprias. Para o estudante, ajuda a entender crime organizado, poder informal e por que instituição fraca abre espaço para máfia. Repare que a família vende proteção, resolve disputa e cobra obediência, exatamente o que o Estado deveria fazer e não faz. Isso rende estudo sério de Direito Penal, corrupção e sociologia jurídica, e treina a leitura de estrutura criminosa: quem manda, quem executa, quem lava o dinheiro e quem protege de fora.",
  "O Advogado do Diabo": "Um advogado talentoso troca ética por vitória, dinheiro e vaidade. A obra é um alerta direto para quem vai advogar: ganhar a qualquer custo pode custar cliente, família e a própria consciência. Para o estudante, repare na sequência das concessões: primeiro defender quem ele sabe que é culpado usando truque, depois aceitar o cliente que não devia, depois chamar vaidade de ambição saudável. Ajuda no Estatuto da OAB, na defesa criminal e na responsabilidade do advogado, e deixa a pergunta que todo profissional deveria fazer antes de aceitar um caso.",
  "Filadélfia": "Um advogado demitido por preconceito processa o escritório e precisa provar discriminação diante de um júri também cheio de preconceitos. É aula de igualdade, prova e coragem profissional. Para o estudante, o ponto forte é ver como se prova o que ninguém admite: documento, comparação com colegas, contradição de testemunha e a coragem de sustentar a tese diante de quem já decidiu contra. Fortalece Direito Constitucional, Direito do Trabalho e acesso à Justiça, e treina empatia sem perder a técnica.",
  "O Sol é para Todos": "Atticus Finch defende um homem negro acusado injustamente em uma cidade racista. Mostra devido processo, presunção de inocência e o dever de defender mesmo quando a multidão já condenou. Para o estudante, é a defesa técnica feita com calma: pergunta curta, prova confrontada, testemunha desmontada sem humilhar, e a coragem de perder sabendo que fez o trabalho certo. Ajuda em presunção de inocência, Tribunal do Júri e Direitos Humanos, e ensina que o advogado não defende só o cliente, defende o processo inteiro.",
  "How to Get Away with Murder": "Uma professora de Direito Penal usa casos reais e segredos perigosos para ensinar defesa criminal. Mostra prova, estratégia e o preço de cruzar a linha entre defender e encobrir. Para o estudante, vale pelo raciocínio de caso: álibi, contradição, prova que falta e a pergunta que muda o rumo do julgamento. Mas assista com olhar crítico, porque a série romantiza atalho ilegal, e justamente aí está o estudo: separar a técnica de defesa, que é legítima, do encobrimento, que é crime. Ajuda em Direito Penal, processo penal e ética profissional.",
  "Law & Order": "Cada episódio separa investigação policial e acusação no tribunal. É uma forma rápida de ver inquérito, denúncia, prova, acordo e julgamento funcionando em sequência. Para o estudante, o formato é o professor: metade do episódio mostra como a prova nasce e pode nascer errada, a outra metade mostra o que sobra dela diante do juiz. Ajuda a separar os papéis de polícia, Ministério Público, defesa e juiz, e treina leitura de caso sem se apaixonar pela primeira versão dos fatos. Ótimo para revisar processo penal em episódios curtos.",
  "O Veredito": "Um advogado em decadência enfrenta um caso de erro médico contra instituição poderosa. Mostra responsabilidade civil, prova pericial e reconstrução profissional sem romantizar a advocacia. Para o estudante, repare no trabalho invisível: achar a testemunha certa, preparar o perito, aguentar a pressão pelo acordo e decidir quando o julgamento vale o risco para o cliente. Ajuda em responsabilidade civil, indenização e prova pericial, e ensina que reputação profissional se reconstrói com preparo, não com discurso.",
  "A Rede Social": "A criação do Facebook vira disputa por sociedade, ideia, contrato e dinheiro. Para estudante, é mapa prático de Direito Empresarial, propriedade intelectual e prova de autoria. Repare como tudo que não foi escrito vira briga depois: quem era sócio, de quem era a ideia, o que foi prometido numa conversa. Ajuda em contratos, sociedade e propriedade intelectual, e deixa a lição mais útil da advocacia preventiva: acordo bom é acordo escrito antes do dinheiro aparecer.",
  "A Grande Aposta": "Poucas pessoas enxergam a fraude do mercado imobiliário antes da crise de 2008. Mostra regulação fraca, incentivo perverso e como documento financeiro esconde risco. Para o estudante de Direito, o ganho é entender que fraude grande raramente é um vilão só: é regra mal feita, fiscal que não fiscaliza, banco que lucra com o risco dos outros e contrato que ninguém lê. Ajuda em Direito Financeiro, regulação e responsabilidade, e treina leitura crítica de documento técnico, habilidade que serve em qualquer área.",
  "Carandiru": "A vida dentro do presídio e o massacre de 1992 mostram o sistema prisional brasileiro sem maquiagem. Ajuda a estudar direitos do preso, violência estatal e falência da pena. Para o estudante, é o encontro entre a lei de execução penal e a realidade: o que a norma promete em saúde, dignidade e ressocialização, e o que a superlotação entrega. Fortalece execução penal, Direitos Humanos e responsabilidade do Estado, e treina o olhar humano sem perder o rigor jurídico ao analisar um massacre cometido por agentes públicos.",
  "Tropa de Elite": "Polícia, corrupção, tráfico e pressão política se misturam no Rio de Janeiro. A obra ajuda a discutir segurança pública, abuso de autoridade e limite da força do Estado. Para o estudante, o estudo está em separar eficácia de legalidade: uma operação pode funcionar e ainda assim violar direito, e é o Direito que diz onde a força pública para. Ajuda em Direito Penal, abuso de autoridade e corrupção, e rende debate sério sobre o que o Estado pode fazer em nome da ordem.",
  "Central do Brasil": "Uma ex-professora que escreve cartas para analfabetos atravessa o Brasil com um menino em busca do pai. Mostra dignidade, acesso a direitos e o Brasil que não aparece no processo. Para o estudante, é o lembrete de que por trás de cada petição existe uma pessoa que muitas vezes nem consegue ler o que assinou. Ajuda em dignidade da pessoa humana, Direito de Família, criança e adolescente e acesso à Justiça, e treina a escuta que nenhum código ensina.",
};

class MarcaFilme {
  const MarcaFilme({this.status = StatusFilme.nenhum, this.progresso = 0, this.temporada = 1, this.episodio = 1, this.minhaNota = 0});
  final StatusFilme status;
  final double progresso; // 0 a 1, filme assistindo
  final int temporada, episodio, minhaNota;
  MarcaFilme copyWith({StatusFilme? status, double? progresso, int? temporada, int? episodio, int? minhaNota}) =>
      MarcaFilme(status: status ?? this.status, progresso: progresso ?? this.progresso, temporada: temporada ?? this.temporada, episodio: episodio ?? this.episodio, minhaNota: minhaNota ?? this.minhaNota);
  Map<String, dynamic> toJson() => {'s': status.name, 'p': progresso, 't': temporada, 'e': episodio, 'n': minhaNota};
  factory MarcaFilme.fromJson(Map<String, dynamic> j) => MarcaFilme(
        status: StatusFilme.values.firstWhere((s) => s.name == j['s'], orElse: () => StatusFilme.nenhum),
        progresso: (j['p'] as num?)?.toDouble() ?? 0,
        temporada: (j['t'] as num?)?.toInt() ?? 1,
        episodio: (j['e'] as num?)?.toInt() ?? 1,
        minhaNota: (j['n'] as num?)?.toInt() ?? 0,
      );
}

String _chaveObraFilme(ObraFilme obra) =>
    obra.titulo.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');

/// Banco e cache mandam. A reserva curada entra so para completar
/// titulos ausentes, entao preview sem chave, banco vazio ou cache
/// parcial nunca mostram catalogo vazio nem categorias zeradas.
List<ObraFilme> mesclarCatalogoFilmesJuridicos(List<ObraFilme> principais) {
  final reservaPorTitulo = {
    for (final obra in reservaFilmesJuridicos) _chaveObraFilme(obra): obra,
  };
  final vistos = <String>{};
  final resultado = <ObraFilme>[];
  for (final obra in [...principais, ...reservaFilmesJuridicos]) {
    if (obra.titulo.trim().isEmpty) continue;
    final chave = _chaveObraFilme(obra);
    if (!vistos.add(chave)) continue;
    final reserva = reservaPorTitulo[chave];
    final curado = beneficiosTematicaJuridica[obra.titulo];
    resultado.add(obra.copyWith(
      poster: obra.poster.isNotEmpty ? obra.poster : reserva?.poster,
      backdrop: obra.backdrop.isNotEmpty ? obra.backdrop : reserva?.backdrop,
      sinopse: sinopsesTematicaJuridica[obra.titulo] ?? (obra.sinopse.isNotEmpty ? obra.sinopse : reserva?.sinopse),
      trailer: obra.trailer.isNotEmpty ? obra.trailer : reserva?.trailer,
      porque: porqueAssistirCompletoTematica[obra.titulo] ?? curado?.$1 ?? (obra.porque.isNotEmpty ? obra.porque : reserva?.porque),
      elenco: obra.elenco.isNotEmpty ? obra.elenco : reserva?.elenco,
      elencoDetalhado: obra.elencoDetalhado.isNotEmpty
          ? obra.elencoDetalhado
          : reserva?.elencoDetalhado,
      providers:
          obra.providers.isNotEmpty ? obra.providers : reserva?.providers,
      ondeAssistirUrl: obra.ondeAssistirUrl.isNotEmpty
          ? obra.ondeAssistirUrl
          : reserva?.ondeAssistirUrl,
      providersAtualizadoEm: obra.providersAtualizadoEm.isNotEmpty
          ? obra.providersAtualizadoEm
          : reserva?.providersAtualizadoEm,
      beneficios: obra.beneficios.isNotEmpty ? obra.beneficios : (curado?.$2 ?? reserva?.beneficios),
      temasEstudo: obra.temasEstudo.isNotEmpty ? obra.temasEstudo : (curado?.$3 ?? reserva?.temasEstudo),
      diretor: obra.diretor.isNotEmpty ? obra.diretor : reserva?.diretor,
      classificacao: obra.classificacao.isNotEmpty ? obra.classificacao : reserva?.classificacao,
      temporadas: obra.temporadas > 0 ? obra.temporadas : reserva?.temporadas,
      episodios: obra.episodios > 0 ? obra.episodios : reserva?.episodios,
      notaCritica: obra.notaCritica > 0 ? obra.notaCritica : reserva?.notaCritica,
      dataLancamento: obra.dataLancamento.isNotEmpty ? obra.dataLancamento : reserva?.dataLancamento,
      redes: obra.redes.isNotEmpty ? obra.redes : reserva?.redes,
      semelhantes: obra.semelhantes.isNotEmpty ? obra.semelhantes : reserva?.semelhantes,
      premios: obra.premios.isNotEmpty ? obra.premios : reserva?.premios,
    ));
  }
  return resultado;
}


/// Texto da imagem de compartilhar, separado para teste:
/// titulo, chamada para assistir e streamings reais da obra.
String linkCompartilharFilme(ObraFilme obra) =>
    'https://direitoprime.com.br/ir/filme/${Uri.encodeComponent(obra.id)}';

/// Texto do WhatsApp dividido por paragrafos, ordem de Mason em
/// 2026-12-21: titulo, porque assistir, onde assistir e link que
/// abre direto no aplicativo, sem aplicativo cai no site e loja.
String textoCompartilharFilme(ObraFilme obra) {
  final onde = obra.providers.isEmpty
      ? 'Procure nos serviços legais no Brasil.'
      : 'Assista em: ${obra.providers.map((e) => e.nome).toSet().take(6).join(', ')}.';
  final paragrafos = <String>[
    '🎬 ${obra.titulo}${obra.ano.isEmpty ? '' : ' (${obra.ano})'}',
    if (obra.porque.trim().isNotEmpty) obra.porque.trim(),
    onde,
    'Veja no Estudos Jurídicos, uso profissional. Android, Apple e Web:',
    linkCompartilharFilme(obra),
  ];
  return paragrafos.join('\n\n');
}

Future<ui.Image?> _imagemObraCompartilhar(ObraFilme obra) async {
  try {
    final embutida = assetCapaFilmeEmbutida(obra.poster) ??
        assetCapaFilmeEmbutida(obra.backdrop);
    if (embutida != null) {
      final dados = await rootBundle.load(embutida);
      final codec = await ui.instantiateImageCodec(dados.buffer.asUint8List());
      final quadro = await codec.getNextFrame();
      return quadro.image;
    }
    final url = obra.backdrop.isNotEmpty ? obra.backdrop : obra.poster;
    if (url.isEmpty) return null;
    final completer = Completer<ui.Image?>();
    final fluxo = NetworkImage(url).resolve(const ImageConfiguration());
    late final ImageStreamListener ouvinte;
    ouvinte = ImageStreamListener(
      (info, _) {
        fluxo.removeListener(ouvinte);
        if (!completer.isCompleted) completer.complete(info.image);
      },
      onError: (_, __) {
        fluxo.removeListener(ouvinte);
        if (!completer.isCompleted) completer.complete(null);
      },
    );
    fluxo.addListener(ouvinte);
    return completer.future.timeout(const Duration(seconds: 8),
        onTimeout: () => null);
  } catch (_) {
    return null;
  }
}

void _textoImagemCompartilhar(
  Canvas canvas,
  String texto, {
  required double x,
  required double y,
  required double largura,
  required double tamanho,
  FontWeight peso = FontWeight.w400,
  Color cor = Colors.white,
  int maxLinhas = 4,
  double alturaLinha = 1.25,
}) {
  final pintor = TextPainter(
    text: TextSpan(
      text: texto,
      style: TextStyle(color: cor, fontSize: tamanho, fontWeight: peso, height: alturaLinha),
    ),
    textDirection: TextDirection.ltr,
    maxLines: maxLinhas,
    ellipsis: '…',
  )..layout(maxWidth: largura);
  pintor.paint(canvas, Offset(x, y));
}

/// Imagem 1080 por 1350 para WhatsApp: fundo e a capa da obra
/// ampliada e escurecida, capa em destaque, titulo, sinopse
/// curta, onde assistir nos streamings e marca do aplicativo.
Future<List<int>> gerarImagemCompartilharFilme(ObraFilme obra) async {
  const largura = 1080.0;
  const altura = 1350.0;
  final gravador = ui.PictureRecorder();
  final canvas = Canvas(gravador, const Rect.fromLTWH(0, 0, largura, altura));
  canvas.drawRect(const Rect.fromLTWH(0, 0, largura, altura),
      Paint()..color = const Color(0xFF181819));
  final imagem = await _imagemObraCompartilhar(obra);
  if (imagem != null) {
    final origem = Rect.fromLTWH(0, 0, imagem.width.toDouble(), imagem.height.toDouble());
    canvas.drawImageRect(imagem, origem, const Rect.fromLTWH(0, 0, largura, altura),
        Paint()..filterQuality = FilterQuality.high);
  }
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, largura, altura),
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        const Offset(0, altura),
        [Colors.black.withValues(alpha: 0.42), Colors.black.withValues(alpha: 0.94)],
      ),
  );
  _textoImagemCompartilhar(canvas, 'TEMÁTICA JURÍDICA',
      x: 72, y: 64, largura: 900, tamanho: 34, peso: FontWeight.w400,
      cor: const Color(0xFFFF4D6D), maxLinhas: 1);
  if (imagem != null) {
    final capa = RRect.fromRectAndRadius(
        const Rect.fromLTWH(72, 150, 430, 645), const Radius.circular(36));
    canvas.save();
    canvas.clipRRect(capa);
    canvas.drawImageRect(
      imagem,
      Rect.fromLTWH(0, 0, imagem.width.toDouble(), imagem.height.toDouble()),
      const Rect.fromLTWH(72, 150, 430, 645),
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();
    canvas.drawRRect(capa,
        Paint()..color = Colors.white.withValues(alpha: 0.35)..style = PaintingStyle.stroke..strokeWidth = 3);
  }
  _textoImagemCompartilhar(canvas, obra.titulo,
      x: 72, y: 850, largura: 936, tamanho: 72, peso: FontWeight.w400, maxLinhas: 2, alturaLinha: 1.08);
  final meta = [obra.tipoRotulo, if (obra.ano.isNotEmpty) obra.ano, if (obra.duracao.isNotEmpty) obra.duracao, if (obra.nota > 0) 'Nota ${obra.nota.toStringAsFixed(1)}'].join('  ·  ');
  _textoImagemCompartilhar(canvas, meta,
      x: 72, y: 1015, largura: 936, tamanho: 34, cor: const Color(0xFFD4D4D8), maxLinhas: 1);
  final onde = obra.providers.isEmpty
      ? 'Procure nos serviços legais no Brasil'
      : 'Assista em ${obra.providers.map((e) => e.nome).toSet().take(6).join(', ')}';
  final faixa = RRect.fromRectAndRadius(
      const Rect.fromLTWH(72, 1085, 936, 112), const Radius.circular(56));
  canvas.drawRRect(faixa, Paint()..color = _vermelho);
  _textoImagemCompartilhar(canvas, onde,
      x: 118, y: 1122, largura: 850, tamanho: 36, peso: FontWeight.w400, maxLinhas: 1);
  // Logo do aplicativo, Estudos Juridicos uso profissional, e
  // tags Android, Apple e Web, ordem de Mason em 2026-12-21.
  try {
    final dadosLogo = await rootBundle.load('assets/images/logo-estudos-juridicos.webp');
    final codecLogo = await ui.instantiateImageCodec(dadosLogo.buffer.asUint8List());
    final logo = (await codecLogo.getNextFrame()).image;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(72, 1222, 84, 84), const Radius.circular(42)));
    canvas.drawImageRect(logo, Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
        const Rect.fromLTWH(72, 1222, 84, 84), Paint()..filterQuality = FilterQuality.high);
    canvas.restore();
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'filmes_juridicos-logo-share');
  }
  _textoImagemCompartilhar(canvas, 'Estudos Jurídicos',
      x: 176, y: 1228, largura: 500, tamanho: 36, peso: FontWeight.w400, maxLinhas: 1);
  _textoImagemCompartilhar(canvas, 'USO PROFISSIONAL  ·  direitoprime.com.br',
      x: 176, y: 1272, largura: 560, tamanho: 24, peso: FontWeight.w400,
      cor: const Color(0xFFFF8FA3), maxLinhas: 1);
  var tagX = 760.0;
  for (final tag in const ['Android', 'Apple', 'Web']) {
    final larguraTag = tag == 'Android' ? 128.0 : 92.0;
    if (tagX + larguraTag > 1008) tagX = 760;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(tagX, 1240, larguraTag, 48), const Radius.circular(24)),
        Paint()..color = Colors.white.withValues(alpha: 0.14));
    _textoImagemCompartilhar(canvas, tag, x: tagX + 14, y: 1250, largura: larguraTag - 20,
        tamanho: 24, peso: FontWeight.w400, maxLinhas: 1);
    tagX += larguraTag + 12;
  }
  final figura = gravador.endRecording();
  final resultado = await figura.toImage(largura.toInt(), altura.toInt());
  final dados = await resultado.toByteData(format: ui.ImageByteFormat.png);
  if (dados == null) throw StateError('imagem de compartilhar vazia');
  return dados.buffer.asUint8List();
}

SupabaseClient? get _db {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

/// Secoes do Descobrir em carrossel, ordem de Mason em
/// 2026-12-19: nada de grade unica de Catalogo juridico. Em alta
/// segue a ordem de destaque do catalogo, Maiores notas ordena
/// pela nota e as demais agrupam pelo tema juridico real da obra.
List<(String, List<ObraFilme>)> secoesCarrosselFilmesJuridicos(
    List<ObraFilme> obras) {
  bool tema(ObraFilme o, List<String> termos) {
    final texto = '${o.categorias.join(' ')} ${o.generos.join(' ')}'.toLowerCase();
    return termos.any(texto.contains);
  }

  final maioresNotas = obras.where((o) => o.nota > 0).toList()
    ..sort((a, b) {
      final porNota = b.nota.compareTo(a.nota);
      return porNota != 0 ? porNota : b.ano.compareTo(a.ano);
    });
  final secoes = <(String, List<ObraFilme>)>[
    ('Em alta', obras.take(20).toList()),
    ('Maiores notas', maioresNotas.take(20).toList()),
    ('Criminal', obras.where((o) => tema(o, ['penal', 'crime', 'criminal', 'prisional', 'segurança pública', 'seguranca publica'])).take(20).toList()),
    ('Tribunal e Júri', obras.where((o) => tema(o, ['júri', 'juri', 'tribunal', 'processo', 'militar'])).take(20).toList()),
    ('Advocacia', obras.where((o) => tema(o, ['advocacia', 'advogado'])).take(20).toList()),
    ('Direitos Humanos', obras.where((o) => tema(o, ['direitos humanos', 'ambiental', 'consumidor'])).take(20).toList()),
    ('Séries jurídicas', obras.where((o) => o.ehSerie).take(20).toList()),
    ('Documentários', obras.where((o) => o.ehDoc).take(20).toList()),
  ];
  final titulos = secoes.map((s) => s.$1.toLowerCase()).toSet();
  final categorias = <String>{for (final o in obras) ...o.categorias}.toList()..sort();
  for (final categoria in categorias) {
    if (titulos.contains(categoria.toLowerCase())) continue;
    final itens = obras.where((o) => o.categorias.contains(categoria)).take(20).toList();
    if (itens.length >= 2) secoes.add((categoria, itens));
  }
  return secoes.where((s) => s.$2.isNotEmpty).toList();
}

/// Todas as capas de Filmes no mesmo tamanho, ordem de Mason em
/// 2026-12-19: largura unica, capa 2 por 3, titulo sempre com
/// duas linhas reservadas e meta com uma. Card de carrossel,
/// Continuar assistindo e Ferramentas usam estas medidas.
const larguraCapaFilmeJuridico = 132.0;
const alturaCapaFilmeJuridico = 198.0;
const alturaCardFilmeJuridico = 259.0;

class TelaFilmesJuridicos extends StatefulWidget {
  const TelaFilmesJuridicos({super.key, this.obraIdInicial, this.abaInicial});

  /// Deep link antigo da Tematica, busca geral e Meu Espaco: abre o
  /// detalhe da obra no catalogo novo, sem voltar para a tela antiga.
  final String? obraIdInicial;

  /// descobrir, quero, assistindo, visto ou favoritos.
  final String? abaInicial;
  @override
  State<TelaFilmesJuridicos> createState() => _TelaFilmesJuridicosState();
}

class _TelaFilmesJuridicosState extends State<TelaFilmesJuridicos> {
  static const _kCache = 'tematica_obras_cache_v3';
  static const _kMarcas = 'filmes_juridicos_marcas_v1';
  static const _kFav = 'tematica_favoritos_local_v1';
  List<ObraFilme> _obras = reservaFilmesJuridicos;
  Map<String, MarcaFilme> _marcas = {};
  Set<String> _favoritos = {};
  String _busca = '';
  late String _aba = widget.abaInicial ?? 'descobrir';
  bool _detalheInicialAberto = false;
  String _tipo = 'todos';
  String? _categoria;
  final Set<String> _capasPrecarregadas = {};
  final Stopwatch _relogioCapas = Stopwatch()..start();
  // Regra 705: busca espera 200 ms e catalogo filtrado,
  // categorias e secoes ficam guardados entre builds. Antes
  // cada tecla e cada rebuild varriam e agrupavam o catalogo
  // inteiro de novo, mesmo sem nada ter mudado.
  Timer? _esperaBusca;
  int _versaoMarcasFavoritos = 0;
  List<ObraFilme>? _obrasCategoriasCache;
  List<String> _categoriasCache = const [];
  String? _chaveFiltradasCache;
  List<ObraFilme>? _obrasFiltradasCache;
  List<ObraFilme> _filtradasCache = const [];
  final _alvoBuscaPorObra = Expando<String>('alvoBuscaFilme');
  final _secoesPorLista =
      Expando<List<(String, List<ObraFilme>)>>('secoesFilmes');

  @override
  void dispose() {
    _esperaBusca?.cancel();
    super.dispose();
  }

  void _aoDigitarBusca(String valor) {
    _esperaBusca?.cancel();
    _esperaBusca = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _busca = valor);
    });
  }

  List<(String, List<ObraFilme>)> _secoesMemo(List<ObraFilme> obras) =>
      _secoesPorLista[obras] ??= secoesCarrosselFilmesJuridicos(obras);

  String _alvoBusca(ObraFilme obra) => _alvoBuscaPorObra[obra] ??=
      '${obra.titulo} ${obra.original} ${obra.categorias.join(' ')} '
              '${obra.elenco.join(' ')}'
          .toLowerCase();

  @override
  void initState() {
    super.initState();
    _abrir();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_precarregarCapas());
    });
  }

  /// Precarrega as primeiras capas em lotes pequenos, sem travar
  /// a rolagem nem disputar rede com tudo de uma vez. A metrica
  /// no debug e o tempo ate o primeiro lote ficar pronto no
  /// cache de imagem do Flutter: capa em cache pinta no mesmo
  /// quadro, sem espera de rede nem de decode.
  Future<void> _precarregarCapas() async {
    final urls = <String>[];
    for (final obra in _obras) {
      final url = urlPosterFilmeInstantanea(obra.poster);
      if (url.isEmpty || !_capasPrecarregadas.add(url)) continue;
      urls.add(url);
      if (urls.length >= quantidadePrecacheCapasFilmeJuridico) break;
    }
    var prontas = 0;
    for (var i = 0; i < urls.length; i += lotePrecacheCapasFilmeJuridico) {
      if (!mounted) return;
      final lote = urls.skip(i).take(lotePrecacheCapasFilmeJuridico);
      await Future.wait([
        for (final url in lote)
          precacheImage(providerCapaFilmeJuridico(url), context)
              .then((_) {
            prontas++;
          }).catchError((_) {}), 
      ]);
      if (i == 0 && kDebugMode) {
        debugPrint('[tematica-capas] primeiro lote com $prontas capas '
            'em ${_relogioCapas.elapsedMilliseconds} ms');
      }
    }
  }

  Future<void> _abrir() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _favoritos = (prefs.getStringList(_kFav) ?? []).toSet();
      final marcasRaw = prefs.getString(_kMarcas);
      if (marcasRaw != null && marcasRaw.isNotEmpty) {
        final mapa = jsonDecode(marcasRaw) as Map<String, dynamic>;
        _marcas = mapa.map((k, v) => MapEntry(k, MarcaFilme.fromJson((v as Map).cast<String, dynamic>())));
      }
      final raw = prefs.getString(_kCache);
      if (raw != null && raw.isNotEmpty) {
        final cache = (jsonDecode(raw) as List).cast<Map<String, dynamic>>().map(ObraFilme.fromJson).where((o) => o.titulo.isNotEmpty).toList();
        if (cache.isNotEmpty) {
          _obras = mesclarCatalogoFilmesJuridicos(cache);
        }
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'filmes_juridicos'); }
    _versaoMarcasFavoritos++;
    if (mounted) setState(() {});
    if (mounted) unawaited(_precarregarCapas());
    _abrirObraInicialSeExistir();
    final db = _db;
    if (db == null) return;
    // Catalogo e conta em paralelo, regra 590: a lista leve da
    // reserva e do cache ja esta na tela, e o progresso da pessoa
    // nao espera o catalogo da rede para entrar nas abas pessoais.
    await Future.wait([
      _carregarCatalogoBanco(db),
      _carregarContaFilmes(db),
    ]);
  }

  Future<void> _carregarCatalogoBanco(SupabaseClient db) async {
    try {
      // A tabela real da VPS veio importada sem ativo, destaque
      // nem ordem: filtrar ou ordenar por essas colunas devolve
      // 400 e o catalogo do banco nunca entrava, so a reserva.
      // Lista leve: detalhes_api_json e elenco de todas as
      // obras nao descem para montar a grade. Coluna ausente
      // na VPS cai para a leitura antiga, sem esvaziar a tela.
      Object data;
      try {
        data = await paginarPostgrest(
          (inicio, fim) => db
              .from('tematica_juridica_obras')
              .select(
                'id,tipo,titulo,titulo_original,sinopse,ano,nota,'
                'duracao_min,poster_url,backdrop_url,trailer_youtube_id,'
                'generos,categorias_juridicas,porque_assistir,diretor,'
                'classificacao_indicativa,temporadas,episodios',
              )
              .order('id', ascending: true)
              .range(inicio, fim)
              .timeout(const Duration(seconds: 12)),
        );
      } catch (_) {
        data = await paginarPostgrest(
          (inicio, fim) => db
              .from('tematica_juridica_obras')
              .select('*')
              .order('id', ascending: true)
              .range(inicio, fim)
              .timeout(const Duration(seconds: 12)),
        );
      }
      final obras = (data as List).cast<Map<String, dynamic>>().map(ObraFilme.fromJson).where((o) => o.titulo.isNotEmpty).toList();
      if (obras.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kCache, jsonEncode(obras.map((o) => o.toJson()).toList()));
        if (mounted) {
          setState(() {
            _obras = mesclarCatalogoFilmesJuridicos(obras);
          });
          unawaited(_precarregarCapas());
          _abrirObraInicialSeExistir();
        }
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'filmes_juridicos'); }
  }

  /// Favoritos, quero ver e progresso da conta entram junto do
  /// espelho local, em paralelo com o catalogo.
  Future<void> _carregarContaFilmes(SupabaseClient db) async {
    try {
      final uid = db.auth.currentUser?.id;
      if (uid == null) return;
      // Favoritos, quero ver e progresso em paralelo.
      Future<List<Map<String, dynamic>>> buscar(String tabela, String colunas) =>
          paginarPostgrest(
            (inicio, fim) => db
                .from(tabela)
                .select(colunas)
                .eq('user_id', uid)
                .order('obra_id', ascending: true)
                .range(inicio, fim),
          );
      final resultados = await Future.wait([
        buscar('tematica_favoritos', 'obra_id'),
        buscar('tematica_watchlist', 'obra_id'),
        buscar(
          'tematica_progresso',
          'obra_id,status,progresso,temporada,episodio,minha_nota',
        ).catchError((Object erro, StackTrace stack) {
          registrarErroEstudos(erro, stack, 'filmes_juridicos');
          return <Map<String, dynamic>>[];
        }),
      ]);
      final favs = resultados[0];
      final watch = resultados[1];
      final progressos = resultados[2];
      if (!mounted) return;
      setState(() {
        _versaoMarcasFavoritos++;
        _favoritos = {..._favoritos, for (final l in favs as List) '${(l as Map)['obra_id']}'};
        for (final l in progressos) {
          final linha = (l as Map).cast<String, dynamic>();
          final id = _txt(linha['obra_id']);
          if (id.isEmpty) continue;
          _marcas[id] = MarcaFilme(
            status: StatusFilme.values.firstWhere(
              (s) => s.name == _txt(linha['status']),
              orElse: () => StatusFilme.nenhum,
            ),
            progresso: (linha['progresso'] as num?)?.toDouble() ?? 0,
            temporada: (linha['temporada'] as num?)?.toInt() ?? 1,
            episodio: (linha['episodio'] as num?)?.toInt() ?? 1,
            minhaNota: (linha['minha_nota'] as num?)?.toInt() ?? 0,
          );
        }
        for (final l in watch as List) {
          final id = '${(l as Map)['obra_id']}';
          _marcas.putIfAbsent(id, () => const MarcaFilme(status: StatusFilme.quero));
        }
      });
      await _salvarMarcas();
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'filmes_juridicos'); }
  }

  MarcaFilme _marca(ObraFilme o) => _marcas[o.id] ?? const MarcaFilme();

  Future<void> _salvarMarcas() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMarcas, jsonEncode(_marcas.map((k, v) => MapEntry(k, v.toJson()))));
    await prefs.setStringList(_kFav, _favoritos.toList());
  }

  Future<void> _definirMarca(ObraFilme obra, MarcaFilme marca) async {
    setState(() {
      _versaoMarcasFavoritos++;
      _marcas = {..._marcas, obra.id: marca};
    });
    await _salvarMarcas();
    registrarUsoFuncao('filmes-juridicos', referencia: '${obra.id}:${marca.status.name}');
    // Quero ver sincroniza na watchlist. Assistindo, ja vi,
    // progresso, temporada, episodio e nota sincronizam em
    // tematica_progresso. O espelho local continua valendo offline.
    try {
      final db = _db;
      final uid = db?.auth.currentUser?.id;
      if (db == null || uid == null || obra.id.startsWith('reserva-')) return;
      if (marca.status == StatusFilme.quero) {
        await db.from('tematica_watchlist').upsert({'user_id': uid, 'obra_id': obra.id});
      } else {
        await db.from('tematica_watchlist').delete().eq('user_id', uid).eq('obra_id', obra.id);
      }
      await db.from('tematica_progresso').upsert({
        'user_id': uid,
        'obra_id': obra.id,
        'status': marca.status.name,
        'progresso': marca.progresso.clamp(0, 1),
        'temporada': marca.temporada < 1 ? 1 : marca.temporada,
        'episodio': marca.episodio < 1 ? 1 : marca.episodio,
        'minha_nota': marca.minhaNota.clamp(0, 5),
      });
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'filmes_juridicos'); }
  }

  Future<void> _alternarFavorito(ObraFilme obra) async {
    setState(() {
      _versaoMarcasFavoritos++;
      _favoritos = {..._favoritos};
      _favoritos.contains(obra.id) ? _favoritos.remove(obra.id) : _favoritos.add(obra.id);
    });
    await _salvarMarcas();
    try {
      final db = _db;
      final uid = db?.auth.currentUser?.id;
      if (db == null || uid == null || obra.id.startsWith('reserva-')) return;
      if (_favoritos.contains(obra.id)) {
        await db.from('tematica_favoritos').upsert({'user_id': uid, 'obra_id': obra.id});
      } else {
        await db.from('tematica_favoritos').delete().eq('user_id', uid).eq('obra_id', obra.id);
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'filmes_juridicos'); }
  }

  List<String> get _categorias {
    if (!identical(_obrasCategoriasCache, _obras)) {
      _obrasCategoriasCache = _obras;
      _categoriasCache =
          <String>{for (final o in _obras) ...o.categorias}.toList()..sort();
    }
    return _categoriasCache;
  }

  List<ObraFilme> get _filtradas => _obrasDaAba(_aba);

  List<ObraFilme> _obrasDaAba(String aba) {
    final chave = '$aba|$_busca|$_tipo|${_categoria ?? ''}|'
        '$_versaoMarcasFavoritos';
    if (_chaveFiltradasCache == chave &&
        identical(_obrasFiltradasCache, _obras)) {
      return _filtradasCache;
    }
    final q = _busca.trim().toLowerCase();
    final filtradas = _obras.where((o) {
      final marca = _marca(o);
      final abaOk = switch (aba) {
        'quero' => marca.status == StatusFilme.quero,
        'assistindo' => marca.status == StatusFilme.assistindo,
        'visto' => marca.status == StatusFilme.visto,
        'favoritos' => _favoritos.contains(o.id),
        _ => true,
      };
      if (!abaOk) return false;
      if (_tipo == 'filmes' && (o.ehSerie || o.ehDoc)) return false;
      if (_tipo == 'series' && !o.ehSerie) return false;
      if (_tipo == 'docs' && !o.ehDoc) return false;
      if (_categoria != null && !o.categorias.contains(_categoria)) return false;
      if (q.isEmpty) return true;
      return _alvoBusca(o).contains(q);
    }).toList();
    _chaveFiltradasCache = chave;
    _obrasFiltradasCache = _obras;
    _filtradasCache = filtradas;
    return filtradas;
  }

  void _abrirObraInicialSeExistir() {
    final id = widget.obraIdInicial?.trim() ?? '';
    if (_detalheInicialAberto || id.isEmpty || !mounted) return;
    for (final obra in _obras) {
      if (obra.id == id) {
        _detalheInicialAberto = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _abrirDetalhe(obra);
        });
        return;
      }
    }
  }

  Future<void> _abrirDetalhe(ObraFilme obra) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => _DetalheFilme(
          obra: obra,
          marca: _marca(obra),
          favorito: _favoritos.contains(obra.id),
          onMarca: (m) => _definirMarca(obra, m),
          onFavorito: () => _alternarFavorito(obra),
        )));
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= 1024;
    final margem = desktop ? 32.0 : DesignVacatioTokens.margemTela;
    final filtradas = _filtradas;
    final destaque = _obras.isEmpty ? null : _obras.first;
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    final alturaPainel = desktop ? 225.0 : 250.0 + insetTopo;
    return Scaffold(
      backgroundColor: _fundo,
      body: ListView(padding: const EdgeInsets.only(bottom: 110), children: [
        Stack(clipBehavior: Clip.none, children: [
          Padding(
            padding: EdgeInsets.only(
                top: desktop ? alturaPainel : alturaPainel - 32),
            child: _buscaPadraoInicio(desktop),
          ),
          _painelPadraoInicio(context, destaque, desktop, insetTopo),
        ]),
        Padding(
          padding: EdgeInsets.fromLTRB(margem, 16, margem, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _acoesFilmes(),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final tipo in const [
                  ('todos', 'Todos'),
                  ('filmes', 'Filmes'),
                  ('series', 'Séries'),
                  ('docs', 'Documentários')
                ])
                  Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _chip(tipo.$2, _tipo == tipo.$1,
                          () => setState(() => _tipo = tipo.$1),
                          discreto: true)),
                for (final cat in _categorias)
                  Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _chip(
                          cat,
                          _categoria == cat,
                          () => setState(() =>
                              _categoria = _categoria == cat ? null : cat),
                          discreto: true)),
              ]),
            ),
          ]),
        ),
        if (filtradas.isEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(margem, 24, margem, 0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _borda)),
              child: const Column(children: [
                Icon(Icons.local_movies_outlined, color: _muted, size: 40),
                SizedBox(height: 10),
                Text(
                    'Nada aqui ainda. Descubra uma obra e marque Quero ver, Assistindo ou Já vi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, height: 1.4)),
              ]),
            ),
          )
        else if (_aba == 'descobrir' &&
            _busca.trim().isEmpty &&
            _tipo == 'todos' &&
            _categoria == null) ...[
          // Entrada limpa, regra 590: nada de Continue assistindo
          // montando na hora no Descobrir. A lista da pessoa so
          // aparece ao tocar em Assistindo.
          for (final secao in _secoesMemo(filtradas))
            _secaoCarrosselFilmes(secao.$1, secao.$2, margem),
        ] else
          _secaoCarrosselFilmes(
              _busca.trim().isNotEmpty ? 'Resultados' : 'Sua lista',
              filtradas,
              margem),
      ]),
    );
  }

  /// Carrossel de categoria encostando na direita, sem margem
  /// final, proximo card cortado e sensacao de infinito. Titulo
  /// alinhado a margem e todas as capas no mesmo tamanho.
  Widget _secaoCarrosselFilmes(
      String titulo, List<ObraFilme> obras, double margem) {
    return Padding(
      key: Key('filmes-secao-$titulo'),
      padding: const EdgeInsets.only(top: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: EdgeInsets.only(left: margem, right: margem),
          child: Text(titulo,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: alturaCardFilmeJuridico,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: fisicaCarrosselEstudos,
            cacheExtent: cacheCarrosselEstudos,
            padding: EdgeInsets.only(left: margem),
            itemCount: obras.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _cardObra(obras[i]),
          ),
        ),
      ]),
    );
  }

  /// Painel no mesmo padrao do Inicio, Resumos e Videoaulas:
  /// 250 mais area segura no celular, 225 no desktop, cantos
  /// inferiores de 32, imagem real a direita, veu de leitura a
  /// esquerda e brilho juridico subindo por baixo. Sem contadores
  /// de quero ver, assistindo, ja vi e favoritos no topo.
  Widget _painelPadraoInicio(
      BuildContext context, ObraFilme? destaque, bool desktop, double insetTopo) {
    final imagem = destaque == null
        ? ''
        : (destaque.backdrop.isNotEmpty ? destaque.backdrop : destaque.poster);
    return Container(
      key: const Key('filmes-painel-padrao-inicio'),
      height: desktop ? 225 : 250 + insetTopo,
      decoration: const BoxDecoration(
        color: Color(0xFF050505),
        borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(DesignVacatioTokens.raioPainel)),
        boxShadow: [
          BoxShadow(
              color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 12))
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        if (imagem.isNotEmpty)
          Positioned.fill(
            child: ZoomEntradaCapa(
              alinhamento: const Alignment(0.55, -0.25),
              child: Image(
                image: providerFundoFilmeJuridico(imagem),
                key: const Key('filmes-painel-imagem-real'),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                alignment: const Alignment(0.55, -0.25),
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: Color(0xFF2A060D)),
              ),
            ),
          ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xE6000000), Color(0x99000000), Color(0x26000000)],
                stops: [0, 0.52, 1],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: RepaintBoundary(
            child: BrilhoAmbiente(
                corDestaque: corPrincipalVacatio,
                protegerTituloEsquerda: true),
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                desktop ? 32 : 16, 12 + insetTopo, desktop ? 32 : 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _botaoVoltar(context),
                const Spacer(),
                Text('Filmes',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: desktop ? 32 : 28,
                      fontWeight: FontWeight.w400,
                      height: 1.02,
                      color: Colors.white,
                      shadows: const [Shadow(color: Colors.black, blurRadius: 8)],
                    )),
                Text('Jurídicos',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: desktop ? 34 : 30,
                      fontWeight: FontWeight.w400,
                      height: 1.02,
                      color: const Color(0xFFFF6B8A),
                      shadows: const [
                        Shadow(color: Color(0x8CE61942), blurRadius: 14)
                      ],
                    )),
                const SizedBox(height: 8),
                const Text('Histórias que ensinam Direito.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontStyle: FontStyle.italic,
                      fontSize: 12.5,
                      color: Color(0xE6FFFFFF),
                      shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                    )),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  /// Busca igual a do Inicio: bloco grafite com brilho prata,
  /// titulo centralizado no celular e pilula preta de 60 com
  /// circulo vermelho e lupa, encaixada atras do painel.
  Widget _buscaPadraoInicio(bool desktop) {
    final campo = SizedBox(
      height: DesignVacatioTokens.alturaBusca,
      child: TextField(
        key: const Key('filmes-busca'),
        onChanged: _aoDigitarBusca,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Buscar filme, série ou tema jurídico',
          hintStyle:
              TextStyle(color: Colors.white.withValues(alpha: .72), fontSize: 14),
          prefixIcon: Container(
            width: 40,
            height: 40,
            margin: const EdgeInsets.fromLTRB(10, 10, 12, 10),
            decoration: const BoxDecoration(
                color: corPrincipalVacatio, shape: BoxShape.circle),
            child: const Icon(Icons.search, color: Colors.white, size: 20),
          ),
          filled: true,
          fillColor: const Color(0xFF09090B),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: .15)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: .15)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(color: _vermelho, width: 1.6),
          ),
        ),
      ),
    );
    return Container(
      key: const Key('filmes-busca-padrao-inicio'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B1B1F), Color(0xFF242429)],
        ),
        borderRadius: desktop
            ? BorderRadius.zero
            : const BorderRadius.vertical(
                bottom: Radius.circular(DesignVacatioTokens.raioPainel)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        const Positioned.fill(
          child: RepaintBoundary(
            child: BrilhoAmbiente(prata: true, alturaMaximaIcones: 42),
          ),
        ),
        Padding(
          padding: desktop
              ? const EdgeInsets.fromLTRB(32, 20, 32, 20)
              : const EdgeInsets.fromLTRB(16, 48, 16, 20),
          child: desktop
              ? Row(children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Filmes, em segundos',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.white)),
                        SizedBox(height: 2),
                        Text('Busque por título, série ou tema jurídico',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(fontSize: 12.5, color: Colors.white54)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(width: 520, child: campo),
                ])
              : Column(children: [
                  const Text('Filmes, em segundos',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w300,
                          letterSpacing: .5,
                          color: Colors.white)),
                  const SizedBox(height: 10),
                  campo,
                ]),
        ),
      ]),
    );
  }

  /// Listas pessoais abaixo da busca, iguais as acoes do
  /// Flashcards e dos Resumos: so icone e texto, sem caixa,
  /// sem circulo atras e sem contador no topo.
  Widget _acoesFilmes() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          _acaoFilme('descobrir', Icons.explore_outlined, 'Descobrir'),
          _acaoFilme('quero', Icons.bookmark_border, 'Quero ver'),
          _acaoFilme('assistindo', Icons.play_circle_outline, 'Assistindo'),
          _acaoFilme('visto', Icons.check_circle_outline, 'Já vi'),
          _acaoFilme('favoritos', Icons.favorite_border, 'Favoritos'),
        ]),
      );

  /// Atalho abaixo da busca abre tela nova dedicada com a lista
  /// daquela aba, ordem de Wesley em 2026-12-23. Regra 590:
  /// Descobrir, Quero ver, Assistindo, Ja vi e Favoritos sao
  /// telas proprias com busca, contagem e grade responsiva.
  /// Continue assistindo so existe dentro de Assistindo, com o
  /// progresso da conta, nunca na entrada do Descobrir.
  void _abrirAtalhoFilmes(String aba, IconData icone, String rotulo) {
    var buscaLocal = '';
    Timer? esperaBusca;
    // Regra 705: resultado da tela do atalho guardado por
    // lista base, termo e versao das marcas. Rebuild sem
    // mudanca nao filtra nem ordena o catalogo de novo.
    List<ObraFilme>? baseCache;
    String? termoCache;
    int? versaoCache;
    List<ObraFilme> obrasCache = const [];
    Navigator.of(context).push(MaterialPageRoute(
      settings: RouteSettings(name: '/filmes-juridicos/$aba'),
      builder: (contextoTela) => StatefulBuilder(
        builder: (contextoTela, atualizarTela) {
          final larguraTela = MediaQuery.sizeOf(contextoTela).width;
          final margem = larguraTela >= 1024
              ? 32.0
              : DesignVacatioTokens.margemTela;
          final q = buscaLocal.trim().toLowerCase();
          final base = _obrasDaAba(aba);
          if (!identical(baseCache, base) ||
              termoCache != q ||
              versaoCache != _versaoMarcasFavoritos) {
            var obras = base
                .where((o) => q.isEmpty || _alvoBusca(o).contains(q))
                .toList();
            if (aba == 'assistindo') {
              obras.sort((a, b) {
                final porProgresso =
                    _marca(b).progresso.compareTo(_marca(a).progresso);
                return porProgresso != 0
                    ? porProgresso
                    : a.titulo.compareTo(b.titulo);
              });
            }
            baseCache = base;
            termoCache = q;
            versaoCache = _versaoMarcasFavoritos;
            obrasCache = obras;
          }
          final obras = obrasCache;
          final descricao = switch (aba) {
            'descobrir' => 'Filmes, series e documentarios para estudar Direito.',
            'quero' => 'Obras que voce separou para ver depois.',
            'assistindo' =>
              'Continue assistindo de onde parou, com seu progresso salvo.',
            'visto' => 'Obras que voce ja terminou.',
            'favoritos' => 'Suas obras favoritas, sempre a mao.',
            _ => '',
          };
          final vazio = switch (aba) {
            'quero' =>
              'Nada aqui ainda. Abra uma obra em Descobrir e marque Quero ver.',
            'assistindo' =>
              'Nada aqui ainda. Abra uma obra e marque Assistindo para continuar depois.',
            'visto' =>
              'Nada aqui ainda. Quando terminar uma obra, marque Ja vi.',
            'favoritos' =>
              'Nada aqui ainda. Toque no coracao de uma obra para favoritar.',
            _ => 'Nenhuma obra encontrada nesta busca.',
          };
          // Regra 705: grade em sliver preguicoso dentro da
          // mesma rolagem. Antes GridView com shrinkWrap
          // dentro de ListView montava o catalogo inteiro de
          // uma vez, mesmo o que estava fora da tela.
          final colunas =
              ((larguraTela - margem * 2) / 144).floor().clamp(2, 6);
          return Scaffold(
            key: Key('filmes-atalho-tela-$aba'),
            backgroundColor: _fundo,
            body: SafeArea(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(margem, 12, margem, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            _botaoVoltar(contextoTela),
                            const SizedBox(width: 12),
                            Icon(icone, color: _vermelho, size: 26),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(rotulo,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700)),
                            ),
                            Text(
                                '${obras.length} ${obras.length == 1 ? 'obra' : 'obras'}',
                                style: const TextStyle(
                                    color: _muted, fontSize: 12.5)),
                          ]),
                          const SizedBox(height: 8),
                          Text(descricao,
                              style: const TextStyle(
                                  color: _muted, fontSize: 13, height: 1.35)),
                          const SizedBox(height: 14),
                          TextField(
                            key: Key('filmes-atalho-busca-$aba'),
                            onChanged: (v) {
                              esperaBusca?.cancel();
                              esperaBusca = Timer(
                                const Duration(milliseconds: 200),
                                () {
                                  if (contextoTela.mounted) {
                                    atualizarTela(() => buscaLocal = v);
                                  }
                                },
                              );
                            },
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Buscar nesta lista',
                              hintStyle: const TextStyle(color: _muted),
                              prefixIcon: const Icon(Icons.search,
                                  color: _muted, size: 20),
                              filled: true,
                              fillColor: _card,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (obras.isEmpty)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(margem, 20, margem, 48),
                      sliver: SliverToBoxAdapter(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                              color: _card,
                              borderRadius: BorderRadius.circular(20)),
                          child: Column(children: [
                            const Icon(Icons.local_movies_outlined,
                                color: _muted, size: 40),
                            const SizedBox(height: 10),
                            Text(vazio,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: _muted, height: 1.4)),
                          ]),
                        ),
                      ),
                    )
                  else if (aba == 'descobrir' && q.isEmpty) ...[
                    for (final secao in _secoesMemo(obras))
                      SliverToBoxAdapter(
                        child:
                            _secaoCarrosselFilmes(secao.$1, secao.$2, margem),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 48)),
                  ] else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(margem, 20, margem, 48),
                      sliver: SliverGrid.builder(
                        itemCount: obras.length,
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: colunas,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 12,
                          childAspectRatio: larguraCapaFilmeJuridico /
                              alturaCardFilmeJuridico,
                        ),
                        itemBuilder: (_, i) => FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topLeft,
                          child: _CartaoObraFilme(
                            obra: obras[i],
                            marca: _marca(obras[i]),
                            favorito: _favoritos.contains(obras[i].id),
                            onTap: () async {
                              await _abrirDetalhe(obras[i]);
                              if (contextoTela.mounted) {
                                atualizarTela(() {});
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ));
  }

  Widget _acaoFilme(String aba, IconData icone, String rotulo) {
    final ativo = _aba == aba;
    return GestureDetector(
      key: Key('filmes-acao-$aba'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _abrirAtalhoFilmes(aba, icone, rotulo),
      child: Padding(
        padding: const EdgeInsets.only(right: 22),
        child: Column(children: [
          MolaNumeroMotion(
            valor: ativo ? 1.15 : 1,
            filho: Icon(icone,
                size: 28,
                color: ativo ? _vermelho : const Color(0xFFE4E4E7)),
            construir: (context, escala, filho) =>
                Transform.scale(scale: escala, child: filho),
          ),
          const SizedBox(height: 5),
          Text(rotulo,
              style: TextStyle(
                  color: ativo ? Colors.white : _muted,
                  fontSize: 12.5,
                  fontWeight: ativo ? FontWeight.w400 : FontWeight.w400)),
          const SizedBox(height: 6),
          Container(
            width: 34,
            height: 3,
            decoration: BoxDecoration(
              color: ativo ? _vermelho : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _botaoVoltar(BuildContext context) => BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context));

  Widget _chip(String texto, bool ativo, VoidCallback onTap, {bool discreto = false}) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: ativo ? _vermelho : _card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: ativo ? _vermelho : _borda),
          ),
          child: Text(texto, style: TextStyle(color: ativo ? Colors.white : (discreto ? _muted : Colors.white), fontWeight: FontWeight.w400, fontSize: 13)),
        ),
      );

  Widget _cardObra(ObraFilme obra) => _CartaoObraFilme(
        obra: obra,
        marca: _marca(obra),
        favorito: _favoritos.contains(obra.id),
        onTap: () => _abrirDetalhe(obra),
      );
}

/// Card unico de obra: capa 132 por 198 em todo carrossel, titulo
/// com duas linhas reservadas e meta com uma, para nenhuma capa
/// nascer maior ou menor por titulo curto, longo ou progresso.
class _CartaoObraFilme extends StatelessWidget {
  const _CartaoObraFilme({
    required this.obra,
    required this.marca,
    required this.favorito,
    required this.onTap,
  });
  final ObraFilme obra;
  final MarcaFilme marca;
  final bool favorito;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('filmes-card-${obra.id}'),
      onTap: onTap,
      child: SizedBox(
        width: larguraCapaFilmeJuridico,
        height: alturaCardFilmeJuridico,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            key: Key('filmes-capa-${obra.id}'),
            width: larguraCapaFilmeJuridico,
            height: alturaCapaFilmeJuridico,
            child: Stack(children: [
              Positioned.fill(child: _poster(obra, raio: 16)),
              if (obra.nota > 0)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(999)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.star, color: _dourado, size: 13),
                      const SizedBox(width: 3),
                      Text(obra.nota.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w400)),
                    ]),
                  ),
                ),
              if (favorito)
                const Positioned(right: 8, top: 8, child: Icon(Icons.favorite, color: _vermelho, size: 20)),
              if (marca.status != StatusFilme.nenhum)
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: marca.status == StatusFilme.assistindo && !obra.ehSerie ? 16 : 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(color: _vermelho.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(999)),
                    child: Text(marca.status.rotulo, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w400)),
                  ),
                ),
              if (marca.status == StatusFilme.assistindo && !obra.ehSerie)
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: BarraFluxoMotion(valor: marca.progresso.clamp(0, 1).toDouble(), altura: 4, cor: _vermelho, corCompleta: _vermelho, corTrilha: Colors.black54, mostrarRotulo: false),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: Text(obra.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w400, height: 1.2)),
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 16,
            child: Text([obra.tipoRotulo, if (obra.ano.isNotEmpty) obra.ano, if (marca.status == StatusFilme.assistindo && obra.ehSerie) 'T${marca.temporada} E${marca.episodio}'].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 12, height: 1.3)),
          ),
        ]),
      ),
    );
  }
}

Widget _poster(ObraFilme obra, {double raio = 16}) {
  if (obra.poster.isNotEmpty) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(raio),
      child: Stack(fit: StackFit.expand, children: [
        // A capa desenhada nasce atras na hora: enquanto a rede
        // nao entrega, a pessoa ve titulo e cor da obra, nunca
        // um buraco vazio esperando a imagem.
        _posterDesenhado(obra, raio),
        Image(
          image: providerCapaFilmeJuridico(obra.poster),
          key: Key('filmes-poster-${obra.id}'),
          fit: BoxFit.cover,
          semanticLabel: 'Capa de ${obra.titulo}',
          frameBuilder: (_, filho, frame, sincrono) {
            if (sincrono) return filho;
            return AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              child: filho,
            );
          },
          errorBuilder: (_, __, ___) => const SizedBox.expand(),
        ),
      ]),
    );
  }
  return _posterDesenhado(obra, raio);
}

Widget _posterDesenhado(ObraFilme obra, double raio) {
  final cores = [
    [const Color(0xFF7F1D1D), const Color(0xFF1F0A0E)],
    [const Color(0xFF1E3A8A), const Color(0xFF0A1024)],
    [const Color(0xFF713F12), const Color(0xFF1C1206)],
    [const Color(0xFF134E4A), const Color(0xFF061816)],
  ];
  final par = cores[obra.titulo.hashCode.abs() % cores.length];
  return Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: par),
      borderRadius: BorderRadius.circular(raio),
      border: Border.all(color: _borda),
    ),
    padding: const EdgeInsets.all(10),
    clipBehavior: Clip.hardEdge,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.balance_outlined, color: Color(0xFFFECACA), size: 22),
      const Spacer(),
      Flexible(child: Text(obra.titulo, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, color: Colors.white, fontSize: 15, fontWeight: FontWeight.w400, height: 1.12))),
      if (obra.ano.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(obra.ano, maxLines: 1, style: const TextStyle(color: _muted, fontSize: 12)),
      ],
    ]),
  );
}

class _DetalheFilme extends StatefulWidget {
  const _DetalheFilme({required this.obra, required this.marca, required this.favorito, required this.onMarca, required this.onFavorito});
  final ObraFilme obra;
  final MarcaFilme marca;
  final bool favorito;
  final ValueChanged<MarcaFilme> onMarca;
  final VoidCallback onFavorito;
  @override
  State<_DetalheFilme> createState() => _DetalheFilmeState();
}

class _DetalheFilmeState extends State<_DetalheFilme> {
  late MarcaFilme _marca = widget.marca;
  late bool _favorito = widget.favorito;
  late ObraFilme _obra = widget.obra;

  /// Detalhe de uma obra so, com teto: elenco e onde assistir
  /// nao descem mais com o catalogo inteiro.
  static final _detalhesCache = <String, ObraFilme>{};

  @override
  void initState() {
    super.initState();
    final emCache = _detalhesCache[widget.obra.id];
    if (emCache != null) {
      _obra = emCache;
    } else if (widget.obra.providers.isEmpty &&
        widget.obra.elenco.isEmpty &&
        supabaseAnonKeyVacatio.isNotEmpty) {
      unawaited(_buscarDetalhe());
    }
  }

  Future<void> _buscarDetalhe() async {
    try {
      final linha = await Supabase.instance.client
          .from('tematica_juridica_obras')
          .select('*')
          .eq('id', widget.obra.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 12));
      if (linha == null) return;
      final completa = ObraFilme.fromJson(linha);
      _detalhesCache[completa.id] = completa;
      while (_detalhesCache.length > 24) {
        _detalhesCache.remove(_detalhesCache.keys.first);
      }
      if (mounted) setState(() => _obra = completa);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'filmes_juridicos');
    }
  }

  void _atualizar(MarcaFilme marca) {
    setState(() => _marca = marca);
    widget.onMarca(marca);
  }

  @override
  Widget build(BuildContext context) {
    final obra = _obra;
    final margem = MediaQuery.sizeOf(context).width >= 1024 ? 56.0 : 20.0;
    return Scaffold(
      backgroundColor: _fundo,
      body: ListView(padding: const EdgeInsets.only(bottom: 110), children: [
        Stack(children: [
          SizedBox(
            height: 300,
            width: double.infinity,
            child: (obra.backdrop.isNotEmpty || obra.poster.isNotEmpty)
                ? Image(image: providerFundoFilmeJuridico(obra.backdrop.isNotEmpty ? obra.backdrop : obra.poster), fit: BoxFit.cover, alignment: const Alignment(0, -0.25), errorBuilder: (_, __, ___) => _poster(obra, raio: 0))
                : _posterDesenhado(obra, 0),
          ),
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: 0.15), _fundo])))),
          Padding(
            padding: EdgeInsets.fromLTRB(margem, 16, margem, 0),
            child: Row(children: [
              BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
              const Spacer(),
              Semantics(
                button: true,
                label: 'Compartilhar ${obra.titulo}',
                child: GestureDetector(
                  key: const Key('filmes-compartilhar'),
                  onTap: () => _compartilharObra(obra),
                  child: Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: 0.45), border: Border.all(color: Colors.white.withValues(alpha: 0.20))), child: const Icon(Icons.share_outlined, color: Colors.white)),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  setState(() => _favorito = !_favorito);
                  widget.onFavorito();
                },
                child: Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: 0.45), border: Border.all(color: Colors.white.withValues(alpha: 0.20))), child: Icon(_favorito ? Icons.favorite : Icons.favorite_border, color: _favorito ? _vermelho : Colors.white)),
              ),
            ]),
          ),
        ]),
        Padding(
          padding: EdgeInsets.fromLTRB(margem, 4, margem, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 104, height: 156, child: _poster(obra, raio: 14)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(obra.titulo, style: const TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, height: 1.1)),
                  if (obra.original.isNotEmpty && obra.original != obra.titulo) ...[
                    const SizedBox(height: 4),
                    Text(obra.original, style: const TextStyle(color: _muted)),
                  ],
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    _meta(obra.tipoRotulo),
                    if (obra.ano.isNotEmpty) _meta(obra.ano),
                    if (obra.duracao.isNotEmpty) _meta(obra.duracao),
                    if (obra.nota > 0) _meta('★ ${obra.nota.toStringAsFixed(1)}'),
                    for (final c in obra.categorias) _meta(c),
                    for (final g in obra.generos.take(3)) _meta(g),
                  ]),
                ]),
              ),
            ]),
            const SizedBox(height: 22),
            Row(children: [
              for (final status in [StatusFilme.quero, StatusFilme.assistindo, StatusFilme.visto])
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: status == StatusFilme.visto ? 0 : 8),
                    child: GestureDetector(
                      onTap: () => _atualizar(_marca.copyWith(status: _marca.status == status ? StatusFilme.nenhum : status, progresso: status == StatusFilme.visto ? 1 : _marca.progresso)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
                        decoration: BoxDecoration(color: _marca.status == status ? _vermelho : _card, borderRadius: BorderRadius.circular(16), border: Border.all(color: _marca.status == status ? _vermelho : _borda)),
                        child: Column(children: [
                          Icon(status.icone, color: Colors.white, size: 22),
                          const SizedBox(height: 5),
                          Text(status.rotulo, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w400, fontSize: 13)),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
            if (_marca.status == StatusFilme.assistindo) ...[
              const SizedBox(height: 20),
              _titulo('Seu progresso'),
              if (obra.ehSerie)
                Row(children: [
                  Expanded(child: _contador('Temporada', _marca.temporada, (v) => _atualizar(_marca.copyWith(temporada: v)))),
                  const SizedBox(width: 12),
                  Expanded(child: _contador('Episódio', _marca.episodio, (v) => _atualizar(_marca.copyWith(episodio: v)))),
                ])
              else ...[
                Slider(
                  value: _marca.progresso.clamp(0, 1),
                  activeColor: _vermelho,
                  inactiveColor: _borda,
                  onChanged: (v) => _atualizar(_marca.copyWith(progresso: v)),
                ),
                Text('${(_marca.progresso * 100).round()}% assistido', style: const TextStyle(color: _muted)),
              ],
            ],
            const SizedBox(height: 20),
            _titulo('Sua nota'),
            Row(children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: 'Dar nota $i de 5',
                  onPressed: () => _atualizar(_marca.copyWith(minhaNota: _marca.minhaNota == i ? 0 : i)),
                  icon: Icon(i <= _marca.minhaNota ? Icons.star : Icons.star_border, color: _dourado, size: 30),
                ),
            ]),
            if (obra.sinopse.isNotEmpty) ...[
              const SizedBox(height: 14),
              _titulo('Sinopse'),
              Text(obra.sinopse, style: const TextStyle(color: Color(0xFFE4E4E7), height: 1.55)),
            ],
            if (obra.porque.isNotEmpty) ...[
              const SizedBox(height: 20),
              _titulo('Por que assistir'),
              Text(obra.porque, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFE4E4E7), height: 1.55)),
              const SizedBox(height: 12),
              Semantics(
                button: true,
                label: 'Ver tudo sobre por que assistir ${obra.titulo}',
                child: GestureDetector(
                  key: const Key('filmes-porque-ver-tudo'),
                  onTap: () => _abrirPorqueCompleto(obra),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                    decoration: BoxDecoration(color: _vermelho, borderRadius: BorderRadius.circular(999)),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text('Ver tudo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w400)),
                    ]),
                  ),
                ),
              ),
            ],
            if (obra.beneficios.isNotEmpty) ...[
              const SizedBox(height: 20),
              _titulo('O que você ganha como estudante de Direito'),
              for (final beneficio in obra.beneficios)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.check_circle, color: _vermelho, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(beneficio, style: const TextStyle(color: Color(0xFFE4E4E7), height: 1.45))),
                  ]),
                ),
            ],
            if (obra.temasEstudo.isNotEmpty) ...[
              const SizedBox(height: 10),
              _titulo('Temas para estudar depois'),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final tema in obra.temasEstudo) _meta(tema)]),
            ],
            if (obra.trailer.isNotEmpty) ...[
              const SizedBox(height: 24),
              _titulo('Trailer'),
              GestureDetector(
                key: const Key('filmes-trailer'),
                onTap: () => _abrirLinkFilme('https://www.youtube.com/watch?v=${obra.trailer}', 'Não foi possível abrir o trailer agora.'),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(alignment: Alignment.center, children: [
                    Image.network('https://img.youtube.com/vi/${obra.trailer}/hqdefault.jpg', width: double.infinity, height: 210, fit: BoxFit.cover, cacheWidth: 960, errorBuilder: (_, __, ___) => Container(height: 210, color: _card)),
                    Container(width: 68, height: 68, decoration: const BoxDecoration(color: _vermelho, shape: BoxShape.circle), child: const Icon(Icons.play_arrow, color: Colors.white, size: 38)),
                  ]),
                ),
              ),
            ],
            if (obra.diretor.isNotEmpty || obra.classificacao.isNotEmpty || obra.temporadas > 0 || obra.notaCritica > 0 || obra.dataLancamento.isNotEmpty || obra.redes.isNotEmpty) ...[
              const SizedBox(height: 24),
              _titulo('Ficha da obra'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (obra.diretor.isNotEmpty) _meta('Direção: ${obra.diretor}'),
                if (obra.classificacao.isNotEmpty) _meta('Classificação: ${obra.classificacao}'),
                if (obra.temporadas > 0) _meta('${obra.temporadas} temporadas'),
                if (obra.episodios > 0) _meta('${obra.episodios} episódios'),
                if (obra.notaCritica > 0) _meta('Crítica: ${obra.notaCritica.toStringAsFixed(0)}'),
                if (obra.dataLancamento.isNotEmpty) _meta('Lançamento: ${obra.dataLancamento}'),
                for (final rede in obra.redes) _meta(rede),
              ]),
            ],
            if (obra.premios.isNotEmpty) ...[
              const SizedBox(height: 20),
              _titulo('Prêmios e indicações'),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final premio in obra.premios.take(12)) _meta(premio)]),
            ],
            if (obra.semelhantes.isNotEmpty) ...[
              const SizedBox(height: 20),
              _titulo('Parecidos para continuar'),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final titulo in obra.semelhantes.take(12)) _meta(titulo)]),
            ],
            if (obra.elencoDetalhado.isNotEmpty) ...[
              const SizedBox(height: 20),
              _titulo('Elenco'),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: fisicaCarrosselEstudos,
                  cacheExtent: cacheCarrosselEstudos,
                  itemCount: obra.elencoDetalhado.take(16).length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final ator = obra.elencoDetalhado[i];
                    return SizedBox(
                      key: Key('filmes-ator-${ator.nome}'),
                      width: 92,
                      child: Column(children: [
                        Container(
                          width: 72,
                          height: 72,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: _card,
                            shape: BoxShape.circle,
                            border: Border.all(color: _borda),
                          ),
                          child: ator.foto.isEmpty
                              ? const Icon(Icons.person_outline, color: _muted, size: 34)
                              : Image.network(
                                  ator.foto,
                                  cacheWidth: 216,
                                  fit: BoxFit.cover,
                                  semanticLabel: 'Foto de ${ator.nome}',
                                  errorBuilder: (_, __, ___) => const Icon(Icons.person_outline, color: _muted, size: 34),
                                ),
                        ),
                        const SizedBox(height: 8),
                        Text(ator.nome, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.25)),
                        if (ator.personagem.isNotEmpty)
                          Text(ator.personagem, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 11.5, height: 1.25)),
                      ]),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 24),
            _ondeAssistir(obra),
          ]),
        ),
      ]),
    );
  }


  /// Folha de baixo para cima com o Por que assistir completo,
  /// ordem de Mason em 2026-12-21: explica cada coisa, por que
  /// um estudante de Direito deveria ver, o que ganha, temas
  /// para estudar depois, sinopse e onde assistir.
  void _abrirPorqueCompleto(ObraFilme obra) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contextoFolha) => DraggableScrollableSheet(
        initialChildSize: 0.82,
        minChildSize: 0.45,
        maxChildSize: 0.96,
        expand: false,
        builder: (_, rolagem) => Container(
          key: const Key('filmes-porque-folha'),
          decoration: const BoxDecoration(
            color: Color(0xFF2E3036),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: ListView(
            controller: rolagem,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 40),
            children: [
              Center(child: Container(width: 46, height: 5, decoration: BoxDecoration(color: _borda, borderRadius: BorderRadius.circular(999)))),
              const SizedBox(height: 18),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 64, height: 96, child: _poster(obra, raio: 12)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(obra.titulo, style: const TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700, height: 1.12)),
                  const SizedBox(height: 6),
                  Text([obra.tipoRotulo, if (obra.ano.isNotEmpty) obra.ano, if (obra.duracao.isNotEmpty) obra.duracao, if (obra.nota > 0) 'Nota ${obra.nota.toStringAsFixed(1)}'].join(' · '), style: const TextStyle(color: _muted)),
                ])),
                IconButton(
                  tooltip: 'Fechar',
                  key: const Key('filmes-porque-fechar'),
                  onPressed: () => Navigator.of(contextoFolha).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ]),
              const SizedBox(height: 22),
              _titulo('Por que um estudante de Direito deveria ver'),
              Text(obra.porque, style: const TextStyle(color: Color(0xFFE4E4E7), height: 1.6, fontSize: 16)),
              if (obra.beneficios.isNotEmpty) ...[
                const SizedBox(height: 22),
                _titulo('O que você ganha assistindo'),
                for (final beneficio in obra.beneficios)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.check_circle, color: _vermelho, size: 21),
                      const SizedBox(width: 10),
                      Expanded(child: Text(beneficio, style: const TextStyle(color: Color(0xFFE4E4E7), height: 1.5, fontSize: 15.5))),
                    ]),
                  ),
              ],
              if (obra.temasEstudo.isNotEmpty) ...[
                const SizedBox(height: 12),
                _titulo('Temas para estudar depois'),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final tema in obra.temasEstudo) _meta(tema)]),
                const SizedBox(height: 10),
                const Text('Depois de assistir, abra cada tema no aplicativo e ligue a cena que você viu com a regra que você estudou. É assim que o filme vira revisão.', style: TextStyle(color: _muted, height: 1.5)),
              ],
              if (obra.sinopse.isNotEmpty) ...[
                const SizedBox(height: 22),
                _titulo('Sinopse'),
                Text(obra.sinopse, style: const TextStyle(color: Color(0xFFE4E4E7), height: 1.6)),
              ],
              const SizedBox(height: 22),
              _titulo('Onde assistir'),
              Text(
                obra.providers.isEmpty
                    ? 'Disponibilidade no Brasil ainda não confirmada para esta obra.'
                    : obra.providers.map((e) => '${e.nome} (${e.rotuloTipo.toLowerCase()})').join(' · '),
                style: const TextStyle(color: Color(0xFFE4E4E7), height: 1.55),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(18), border: Border.all(color: _borda)),
                child: const Text('Cuidado de estudante: filme e série dramatizam o Direito. Use a obra para entender o problema, a prova e o conflito, e confira a regra de verdade na lei e no material do aplicativo.', style: TextStyle(color: _muted, height: 1.55)),
              ),
              const SizedBox(height: 20),
              Semantics(
                button: true,
                label: 'Compartilhar ${obra.titulo}',
                child: GestureDetector(
                  key: const Key('filmes-porque-compartilhar'),
                  onTap: () => _compartilharObra(obra),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(color: _vermelho, borderRadius: BorderRadius.circular(999)),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.share_outlined, color: Colors.white, size: 20),
                      SizedBox(width: 10),
                      Text('Compartilhar esta obra', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w400, fontSize: 16)),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Compartilhar gerando imagem da obra, ordem de Mason em
  /// 2026-12-21: fundo com a capa, capa em destaque, titulo,
  /// onde assistir nos streamings e chamada para assistir,
  /// pronta para mandar no WhatsApp pela folha do sistema.
  Future<void> _compartilharObra(ObraFilme obra) async {
    // Previa animada antes de compartilhar, ordem de Mason em
    // 2026-12-21: a pessoa ve a imagem que vai enviar, animada,
    // com logo e tags, e o texto em paragrafos, antes do WhatsApp.
    List<int> bytes;
    try {
      bytes = await gerarImagemCompartilharFilme(obra);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'filmes_juridicos_compartilhar');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível gerar a imagem para compartilhar agora.')),
        );
      }
      return;
    }
    if (!mounted) return;
    final confirmar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (contexto) => _PreviaCompartilharFilme(obra: obra, bytes: bytes),
    );
    if (confirmar != true) return;
    final nome = 'estudos-juridicos-${obra.titulo.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}.png';
    await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(Uint8List.fromList(bytes), name: nome, mimeType: 'image/png')],
      fileNameOverrides: [nome],
      subject: obra.titulo,
      text: textoCompartilharFilme(obra),
    ));
  }

  Future<void> _abrirLinkFilme(String url, String erro) async {
    final uri = Uri.tryParse(url);
    var abriu = false;
    if (uri != null) {
      try {
        abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'filmes_juridicos'); }
    }
    if (!abriu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro)),
      );
    }
  }

  String _dataDisponibilidade(String valor) {
    final data = DateTime.tryParse(valor)?.toLocal();
    if (data == null) return '';
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(data.day)}/${dois(data.month)}/${data.year}';
  }

  Widget _ondeAssistir(ObraFilme obra) {
    final atualizado = _dataDisponibilidade(obra.providersAtualizadoEm);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _titulo('Onde assistir'),
      Text(
        obra.providers.isEmpty
            ? 'Disponibilidade no Brasil ainda não confirmada para esta obra. Toque para procurar nos serviços legais.'
            : 'Disponível no Brasil nos serviços abaixo. Toque em um serviço para abrir e assistir.',
        style: const TextStyle(color: _muted, height: 1.45),
      ),
      if (atualizado.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text('Disponibilidade atualizada em $atualizado.',
            style: const TextStyle(color: _muted, fontSize: 12)),
      ],
      const SizedBox(height: 14),
      if (obra.providers.isEmpty)
        _cartaoServicoFilme(
          nome: 'Procurar onde assistir',
          detalhe: 'Buscar disponibilidade legal no Brasil',
          acao: 'Procurar',
          logo: '',
          onTap: () => _abrirLinkFilme(
            obra.ondeAssistirUrl.isNotEmpty
                ? obra.ondeAssistirUrl
                : linkProcurarOndeAssistirFilme(obra.titulo),
            'Não foi possível abrir a busca de onde assistir agora.',
          ),
        )
      else
        for (final servico in obra.providers) ...[
          _cartaoServicoFilme(
            nome: servico.nome,
            detalhe: servico.rotuloTipo,
            acao: servico.temLinkDireto ? 'Assistir agora' : 'Abrir serviço',
            logo: servico.logo,
            onTap: () => _abrirLinkFilme(
              servico.linkPara(obra.titulo,
                  linkGeral: obra.ondeAssistirUrl),
              'Não foi possível abrir ${servico.nome} agora.',
            ),
          ),
          const SizedBox(height: 10),
        ],
      const Text(
        'A disponibilidade pode mudar conforme o catálogo de cada serviço.',
        style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
      ),
    ]);
  }

  Widget _cartaoServicoFilme({
    required String nome,
    required String detalhe,
    required String acao,
    required String logo,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$acao em $nome, $detalhe',
      child: Material(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: Key('filmes-onde-assistir-$nome'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borda),
            ),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: logo.isEmpty
                    ? const Icon(Icons.live_tv_outlined,
                        color: _vermelho, size: 28)
                    : Image.network(
                        logo,
                        cacheWidth: 156,
                        fit: BoxFit.cover,
                        semanticLabel: 'Logo de $nome',
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.live_tv_outlined,
                            color: _vermelho,
                            size: 28),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nome,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w400)),
                      const SizedBox(height: 3),
                      Text(detalhe,
                          style: const TextStyle(color: _muted, height: 1.3)),
                    ]),
              ),
              const SizedBox(width: 10),
              Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.open_in_new, color: Colors.white, size: 20),
                const SizedBox(height: 4),
                Text(acao,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w400)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _meta(String texto) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(999), border: Border.all(color: _borda)),
        child: Text(texto, style: const TextStyle(color: Color(0xFFE4E4E7), fontSize: 12, fontWeight: FontWeight.w400)),
      );

  Widget _titulo(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(texto, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
      );

  Widget _contador(String rotulo, int valor, ValueChanged<int> onMudar) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(16), border: Border.all(color: _borda)),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(rotulo, style: const TextStyle(color: _muted, fontSize: 12)),
            Text('$valor', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          ]),
          Column(children: [
            IconButton(tooltip: 'Aumentar $rotulo', onPressed: () => onMudar(valor + 1), icon: const Icon(Icons.add, color: Colors.white)),
            IconButton(tooltip: 'Diminuir $rotulo', onPressed: valor > 1 ? () => onMudar(valor - 1) : null, icon: const Icon(Icons.remove, color: Colors.white)),
          ]),
        ]),
      );
}


/// Carrossel de Filmes Juridicos dentro de Ferramentas. Substitui o
/// carrossel da Tematica antiga: mesma fonte do catalogo novo, cache
/// do aparelho mesclado com a reserva, nunca vazio sem chave.
class CarrosselFilmesJuridicosFerramentas extends StatefulWidget {
  const CarrosselFilmesJuridicosFerramentas({super.key, required this.onVerTodos});
  final VoidCallback onVerTodos;

  @override
  State<CarrosselFilmesJuridicosFerramentas> createState() =>
      _CarrosselFilmesJuridicosFerramentasState();
}

class _CarrosselFilmesJuridicosFerramentasState
    extends State<CarrosselFilmesJuridicosFerramentas> {
  List<ObraFilme> _obras = reservaFilmesJuridicos;

  @override
  void initState() {
    super.initState();
    _carregarCache();
  }

  Future<void> _carregarCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('tematica_obras_cache_v3');
      if (raw == null || raw.isEmpty) return;
      final cache = (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map(ObraFilme.fromJson)
          .where((o) => o.titulo.isNotEmpty)
          .toList();
      if (cache.isNotEmpty && mounted) {
        setState(() => _obras = mesclarCatalogoFilmesJuridicos(cache));
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'filmes_juridicos'); }
  }

  @override
  Widget build(BuildContext context) {
    final obras = _obras.take(12).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Filmes Jurídicos',
                style: TextStyle(
                    fontFamily: 'PlayfairDisplay',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            SizedBox(height: 4),
            Text('Quero ver, assistindo, já vi e favoritos',
                style: TextStyle(color: _muted, height: 1.35)),
          ]),
        ),
        TextButton(
          onPressed: widget.onVerTodos,
          child: const Text('Ver todos'),
        ),
      ]),
      const SizedBox(height: 14),
      SizedBox(
        height: alturaCardFilmeJuridico,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: fisicaCarrosselEstudos,
          cacheExtent: cacheCarrosselEstudos,
          itemCount: obras.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, i) {
            final obra = obras[i];
            return _CartaoObraFilme(
              obra: obra,
              marca: const MarcaFilme(),
              favorito: false,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      TelaFilmesJuridicos(obraIdInicial: obra.id),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}


/// Previa animada do compartilhamento: imagem subindo com escala
/// e brilho, texto em paragrafos e botoes Compartilhar e Cancelar.
class _PreviaCompartilharFilme extends StatelessWidget {
  const _PreviaCompartilharFilme({required this.obra, required this.bytes});
  final ObraFilme obra;
  final List<int> bytes;
  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('previa-compartilhar-filme'),
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(24)),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Prévia do compartilhamento', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('É esta imagem que vai para a pessoa.', style: TextStyle(color: _muted, fontSize: 13)),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutBack,
              builder: (contexto, valor, filho) => Opacity(
                opacity: valor.clamp(0, 1),
                child: Transform.translate(
                  offset: Offset(0, 36 * (1 - valor)),
                  child: Transform.scale(scale: 0.92 + 0.08 * valor, child: filho),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.memory(
                  Uint8List.fromList(bytes),
                  fit: BoxFit.contain,
                  // Regra 705: previa decodifica perto da
                  // largura exibida, nao no arquivo inteiro.
                  cacheWidth: ((MediaQuery.sizeOf(context).width - 56) *
                          MediaQuery.devicePixelRatioOf(context))
                      .round()
                      .clamp(360, 1080),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(14)),
              child: Text(textoCompartilharFilme(obra), style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.45)),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar'))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(
                key: const Key('previa-compartilhar-confirmar'),
                style: FilledButton.styleFrom(backgroundColor: _vermelho),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Compartilhar'),
              )),
            ]),
          ]),
        ),
      ),
    );
  }
}
