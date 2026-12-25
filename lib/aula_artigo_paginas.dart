// Aula do artigo em paginas, botao Fazer aula na folha do Vade.
//
// Arquitetura igual a do conteudo de estudo, ordem de Mason em
// 2026-12-21: texto em JSON no Supabase, imagem e audio no R2,
// nada pesado dentro da build. A aula mora na tabela
// aulas_artigo do Supabase Estudos, linha por lei_slug e
// artigo_numero canonico com ordinal de 1 a 9, conteudo jsonb
// com as cenas, audio_url da aula inteira e imagens jsonb com
// cena, arquivo e url no R2. Leitura publica do ativo, igual
// ao catalogo, sem exigir login. Como reserva de leitura, a
// coluna aula_json de artigo_estudo_conteudo tambem e aceita,
// para a subida do conteudo nao quebrar build antiga.
//
// Ordem de leitura honesta, igual a buscarConteudoEstudoArtigo:
// cache do aparelho com atualizacao em segundo plano, Supabase
// na primeira abertura e, por ultimo, a reserva local do
// Codigo Penal artigos 1 a 10 em assets/aulas-artigo/cp, que
// so entra quando o JSON real for colocado la e declarado no
// pubspec. Sem conteudo em nenhuma fonte, a tela mostra aviso
// de aula em preparo, nunca texto generico fingindo aula.
//
// Formato do JSON aceito, tolerante de proposito:
// {
//   "lei_slug": "codigo-penal",
//   "artigo_numero": "2º",
//   "titulo": "Nome da aula",
//   "cenas": [
//     {
//       "id": "capa",
//       "tipo": "capa",
//       "titulo": "Titulo da cena, opcional",
//       "narracao": "Texto falado e lido da cena.",
//       "destaque": "Trecho do artigo em foco, opcional.",
//       "imagem_arquivo": "cp-art-2-capa.jpg"
//     }
//   ]
// }
// Tambem aceita a linha inteira de aulas_artigo, lista pura de
// paginas na raiz, paginas e etapas no lugar de cenas, texto,
// corpo e conteudo no lugar de narracao, imagem_url e
// audio_url por cena, e caminho relativo de midia, que vira
// endereco do R2 por urlR2Conteudo. imagem_arquivo solto vira
// aulas-artigo/<lei_slug>/<arquivo> no R2, convencao do lote.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'artigo_estudo_conteudo.dart' show chaveNumeroArtigoEstudo;
import 'conteudo_remoto.dart';
import 'modelos_lei.dart' show rotuloArtigoVacatio;
import 'player_global.dart';
import 'registro_erros.dart';
import 'tema_estudos.dart';

/// Uma pagina da aula do artigo.
class PaginaAulaArtigo {
  const PaginaAulaArtigo({
    this.titulo = '',
    this.texto = '',
    this.destaque = '',
    this.imagemUrl = '',
    this.audioUrl = '',
  });

  final String titulo;
  final String texto;
  final String destaque;

  /// Endereco ja resolvido no R2, vazio quando a pagina nao
  /// tem imagem propria.
  final String imagemUrl;

  /// Endereco ja resolvido no R2, vazio quando a pagina nao
  /// tem audio proprio.
  final String audioUrl;

  bool get temConteudo =>
      titulo.isNotEmpty ||
      texto.isNotEmpty ||
      destaque.isNotEmpty ||
      imagemUrl.isNotEmpty;
}

/// Aula completa de um artigo, com a fonte de onde veio.
class AulaArtigo {
  const AulaArtigo({
    this.titulo = '',
    this.paginas = const [],
    this.fonte = '',
    this.audioUrl = '',
  });

  final String titulo;
  final List<PaginaAulaArtigo> paginas;

  /// Audio da aula inteira no R2, coluna audio_url de
  /// aulas_artigo. Vazio quando a narracao ainda nao subiu.
  final String audioUrl;

  /// supabase, cache ou local. Vazio quando nao ha aula.
  final String fonte;

  bool get temConteudo => paginas.any((pagina) => pagina.temConteudo);
}

String _textoAula(Object? valor) =>
    valor is String ? valor.trim() : '';

String _primeiroTextoAula(Map<dynamic, dynamic> mapa, List<String> chaves) {
  for (final chave in chaves) {
    final texto = _textoAula(mapa[chave]);
    if (texto.isNotEmpty) return texto;
  }
  return '';
}

PaginaAulaArtigo _paginaAulaDeMapa(
  Map<dynamic, dynamic> mapa, {
  String leiSlug = '',
  Map<String, String> imagensPorCena = const {},
}) {
  var imagem = _primeiroTextoAula(mapa, ['imagem_url', 'imagem', 'midia_url']);
  if (imagem.isEmpty) {
    final idCena = _primeiroTextoAula(mapa, ['id', 'cena']);
    imagem = imagensPorCena[idCena] ?? '';
  }
  if (imagem.isEmpty) {
    final arquivo = _primeiroTextoAula(mapa, ['imagem_arquivo', 'arquivo']);
    if (arquivo.isNotEmpty && leiSlug.isNotEmpty) {
      // Convencao do lote no R2: aulas-artigo/<lei_slug>/<arquivo>.
      imagem = 'aulas-artigo/$leiSlug/$arquivo';
    }
  }
  return PaginaAulaArtigo(
    titulo: _primeiroTextoAula(mapa, ['titulo', 'nome']),
    texto: _primeiroTextoAula(
        mapa, ['narracao', 'texto', 'corpo', 'conteudo']),
    destaque: _primeiroTextoAula(
        mapa, ['destaque', 'trecho_artigo', 'trecho']),
    imagemUrl: urlR2Conteudo(imagem),
    audioUrl:
        urlR2Conteudo(_primeiroTextoAula(mapa, ['audio_url', 'audio'])),
  );
}

/// Mapa cena para url a partir da coluna imagens de
/// aulas_artigo, lista de objetos com cena, arquivo e url.
Map<String, String> _imagensPorCena(Object? bruto) {
  final mapa = <String, String>{};
  if (bruto is List) {
    for (final item in bruto) {
      if (item is Map) {
        final cena = _primeiroTextoAula(item, ['cena', 'id']);
        final url = _primeiroTextoAula(item, ['url', 'imagem_url']);
        if (cena.isNotEmpty && url.isNotEmpty) mapa[cena] = url;
      }
    }
  }
  return mapa;
}

/// Interpreta o JSON da aula em qualquer uma das fontes,
/// linha de aulas_artigo, conteudo jsonb, cache do aparelho ou
/// reserva local. Devolve aula vazia quando o formato nao traz
/// pagina nenhuma, sem lancar erro para a tela.
AulaArtigo interpretarAulaArtigo(Object? bruto, {String fonte = ''}) =>
    _interpretarAulaArtigo(bruto, fonte: fonte);

AulaArtigo _interpretarAulaArtigo(
  Object? bruto, {
  String fonte = '',
  String leiSlugContexto = '',
  Map<String, String> imagensContexto = const {},
}) {
  var valor = bruto;
  if (valor is String && valor.trim().isNotEmpty) {
    try {
      valor = jsonDecode(valor);
    } catch (_) {
      return const AulaArtigo();
    }
  }
  if (valor is List) {
    final paginas = [
      for (final item in valor)
        if (item is Map) _paginaAulaDeMapa(item),
    ].where((pagina) => pagina.temConteudo).toList();
    return AulaArtigo(paginas: paginas, fonte: fonte);
  }
  if (valor is! Map) return const AulaArtigo();
  final mapa = valor;
  final leiSlugProprio = _primeiroTextoAula(mapa, ['lei_slug', 'slug']);
  final leiSlug = leiSlugProprio.isNotEmpty ? leiSlugProprio : leiSlugContexto;
  final imagens = {...imagensContexto, ..._imagensPorCena(mapa['imagens'])};
  final audioAula =
      urlR2Conteudo(_primeiroTextoAula(mapa, ['audio_url', 'audio']));
  // Linha de aulas_artigo guarda a aula dentro de conteudo, e
  // a reserva de artigo_estudo_conteudo dentro de aula_json.
  // Titulo, audio e imagens da linha vencem os de dentro.
  for (final chave in ['conteudo', 'aula_json', 'aula', 'aula_paginas']) {
    final dentro = mapa[chave];
    if (dentro is Map || dentro is List || dentro is String) {
      final aula = _interpretarAulaArtigo(
        dentro,
        fonte: fonte,
        leiSlugContexto: leiSlug,
        imagensContexto: imagens,
      );
      if (aula.temConteudo) {
        final tituloLinha = _primeiroTextoAula(mapa, ['titulo', 'nome']);
        return AulaArtigo(
          titulo: tituloLinha.isNotEmpty ? tituloLinha : aula.titulo,
          paginas: aula.paginas,
          fonte: fonte,
          audioUrl: audioAula.isNotEmpty ? audioAula : aula.audioUrl,
        );
      }
    }
  }
  Object? listaBruta;
  for (final chave in ['cenas', 'paginas', 'etapas']) {
    if (mapa[chave] is List) {
      listaBruta = mapa[chave];
      break;
    }
  }
  final paginas = <PaginaAulaArtigo>[
    if (listaBruta is List)
      for (final item in listaBruta)
        if (item is Map)
          _paginaAulaDeMapa(item,
              leiSlug: leiSlug, imagensPorCena: imagens),
  ].where((pagina) => pagina.temConteudo).toList();
  if (paginas.isEmpty &&
      _primeiroTextoAula(mapa, ['narracao', 'texto', 'corpo']).isNotEmpty) {
    paginas.add(
        _paginaAulaDeMapa(mapa, leiSlug: leiSlug, imagensPorCena: imagens));
  }
  return AulaArtigo(
    titulo: _primeiroTextoAula(mapa, ['titulo', 'nome']),
    paginas: paginas,
    fonte: fonte,
    audioUrl: audioAula,
  );
}

/// Reserva local somente do Codigo Penal, artigos 1 a 10, o
/// lote piloto das aulas do artigo. Fora dele devolve vazio e
/// a tela fica so com Supabase e cache.
String caminhoFallbackLocalAula(String leiSlug, String artigoNumero) {
  if (leiSlug.trim().toLowerCase() != 'cp') return '';
  final numero = int.tryParse(chaveNumeroArtigoEstudo(artigoNumero));
  if (numero == null || numero < 1 || numero > 10) return '';
  return 'assets/aulas-artigo/cp/cp-art-$numero.json';
}

final _cacheAulaArtigo = <String, AulaArtigo>{};
final _buscasAulaArtigo = <String, Future<AulaArtigo>>{};

/// Busca a aula do artigo sem travar a folha: cache do
/// aparelho primeiro com atualizacao em segundo plano,
/// Supabase na primeira abertura e reserva local do CP 1 a 10
/// por ultimo. A leitura de aulas_artigo e publica para o
/// ativo, igual ao catalogo, entao nao exige login.
Future<AulaArtigo> buscarAulaArtigo({
  required String leiSlug,
  required String artigoNumero,
  bool ehAdct = false,
}) {
  final slug = leiSlug.trim().toLowerCase();
  final chaveNumero =
      chaveNumeroArtigoEstudo(artigoNumero, ehAdct: ehAdct);
  if (slug.isEmpty || chaveNumero.isEmpty) {
    return Future.value(const AulaArtigo());
  }
  final chaveCache = '$slug|$chaveNumero';
  final emMemoria = _cacheAulaArtigo[chaveCache];
  if (emMemoria != null) return Future.value(emMemoria);
  return _buscasAulaArtigo.putIfAbsent(chaveCache, () async {
    try {
      final doAparelho = await CacheConteudoRemoto.lerJsonCache(
        'aulas_artigo/$slug/$chaveNumero',
      );
      final doCache = interpretarAulaArtigo(doAparelho, fonte: 'cache');
      if (doCache.temConteudo) {
        _cacheAulaArtigo[chaveCache] = doCache;
        unawaited(_atualizarAulaArtigo(slug, chaveNumero));
        return doCache;
      }
      final doBanco = await _atualizarAulaArtigo(slug, chaveNumero);
      if (doBanco.temConteudo) return doBanco;
      return await _aulaFallbackLocal(slug, artigoNumero);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'aula_artigo_paginas');
      return _aulaFallbackLocal(slug, artigoNumero);
    } finally {
      _buscasAulaArtigo.remove(chaveCache);
    }
  });
}

/// Variantes de slug entre o aplicativo e a tabela: no app o
/// Codigo Penal e cp, na tabela do lote e codigo-penal.
List<String> _variantesSlugAula(String slug) {
  return switch (slug) {
    'cp' => const ['cp', 'codigo-penal'],
    'codigo-penal' => const ['codigo-penal', 'cp'],
    _ => [slug],
  };
}

/// Variantes do numero entre o aplicativo e a tabela: chave
/// sem ordinal e canonico com ordinal de 1 a 9, 10 sem.
List<String> _variantesNumeroAula(String chaveNumero) {
  final numero = int.tryParse(chaveNumero);
  if (numero != null && numero >= 1 && numero <= 9) {
    return [chaveNumero, '$numero\u00ba'];
  }
  return [chaveNumero];
}

Future<AulaArtigo> _atualizarAulaArtigo(
  String slug,
  String chaveNumero,
) async {
  if (supabaseAnonKey.isEmpty) return const AulaArtigo();
  // Fonte principal: tabela aulas_artigo, conteudo jsonb com
  // as cenas, audio_url e imagens no R2. Tabela ainda nao
  // criada na VPS cai no catch e segue para a reserva, sem
  // quebrar a folha.
  try {
    final linha = await Supabase.instance.client
        .from('aulas_artigo')
        .select()
        .inFilter('lei_slug', _variantesSlugAula(slug))
        .inFilter('artigo_numero', _variantesNumeroAula(chaveNumero))
        .eq('ativo', true)
        .limit(1)
        .maybeSingle()
        .timeout(const Duration(seconds: 8));
    if (linha != null) {
      final aula = interpretarAulaArtigo(linha, fonte: 'supabase');
      if (aula.temConteudo) {
        _cacheAulaArtigo['$slug|$chaveNumero'] = aula;
        await CacheConteudoRemoto.gravarJsonCache(
          'aulas_artigo/$slug/$chaveNumero',
          linha,
        );
        return aula;
      }
    }
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'aula_artigo_supabase');
  }
  // Reserva de leitura: aula_json na linha de
  // artigo_estudo_conteudo, somente para pessoa logada, igual
  // ao conteudo de estudo.
  try {
    if (Supabase.instance.client.auth.currentUser == null) {
      return const AulaArtigo();
    }
    final linha = await Supabase.instance.client
        .from('artigo_estudo_conteudo')
        .select()
        .eq('lei_slug', slug)
        .eq('artigo_numero', chaveNumero)
        .eq('ativo', true)
        .maybeSingle()
        .timeout(const Duration(seconds: 8));
    if (linha == null) return const AulaArtigo();
    final aula = interpretarAulaArtigo(linha, fonte: 'supabase');
    if (!aula.temConteudo) return const AulaArtigo();
    _cacheAulaArtigo['$slug|$chaveNumero'] = aula;
    await CacheConteudoRemoto.gravarJsonCache(
      'aulas_artigo/$slug/$chaveNumero',
      linha,
    );
    return aula;
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'aula_artigo_estudo_supabase');
    return const AulaArtigo();
  }
}

Future<AulaArtigo> _aulaFallbackLocal(
  String slug,
  String artigoNumero,
) async {
  final caminho = caminhoFallbackLocalAula(slug, artigoNumero);
  if (caminho.isEmpty) return const AulaArtigo();
  try {
    final bruto = await rootBundle.loadString(caminho);
    return interpretarAulaArtigo(bruto, fonte: 'local');
  } catch (_) {
    // Reserva ainda nao colocada no pacote ou nao declarada no
    // pubspec: a tela mostra aula em preparo, sem erro na cara
    // da pessoa e sem conteudo inventado.
    return const AulaArtigo();
  }
}

typedef BuscadorAulaArtigo = Future<AulaArtigo> Function();

/// Tela da aula em paginas, aberta pelo botao Fazer aula na
/// folha do artigo. Fundo cinza escuro corFundo, cards em
/// corSuperficieLista e texto em peso normal w400 explicito,
/// hierarquia por tamanho e cor, seguindo as regras recentes
/// de fundo e de comentario sem negrito.
class TelaAulaArtigoPaginas extends StatefulWidget {
  const TelaAulaArtigoPaginas({
    super.key,
    required this.leiNome,
    required this.leiSlug,
    required this.artigoNumero,
    this.artigoTitulo = '',
    this.ehAdct = false,
    this.buscador,
  });

  final String leiNome;
  final String leiSlug;
  final String artigoNumero;
  final String artigoTitulo;
  final bool ehAdct;

  /// Injetavel para teste, igual ao buscador da Videoaula.
  final BuscadorAulaArtigo? buscador;

  @override
  State<TelaAulaArtigoPaginas> createState() =>
      _TelaAulaArtigoPaginasState();
}

class _TelaAulaArtigoPaginasState extends State<TelaAulaArtigoPaginas> {
  final _controladorPaginas = PageController();
  AulaArtigo? _aula;
  bool _carregando = true;
  int _paginaAtual = 0;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _controladorPaginas.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final buscador = widget.buscador ??
        () => buscarAulaArtigo(
              leiSlug: widget.leiSlug,
              artigoNumero: widget.artigoNumero,
              ehAdct: widget.ehAdct,
            );
    AulaArtigo aula;
    try {
      aula = await buscador();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'aula_artigo_tela');
      aula = const AulaArtigo();
    }
    if (!mounted) return;
    setState(() {
      _aula = aula;
      _carregando = false;
    });
  }

  String get _rotuloArtigo => rotuloArtigoVacatio(widget.artigoNumero);

  void _irParaPagina(int pagina) {
    final total = _aula?.paginas.length ?? 0;
    if (pagina < 0 || pagina >= total) return;
    _controladorPaginas.animateToPage(
      pagina,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _ouvirPagina(PaginaAulaArtigo pagina) {
    if (pagina.audioUrl.isEmpty) return;
    unawaited(PlayerGlobalVacatio.instancia.tocarFaixa(
      FaixaPlayerGlobal(
        id: 'aula-artigo:${widget.leiSlug}:${widget.artigoNumero}'
            ':${_paginaAtual + 1}',
        titulo: pagina.titulo.isEmpty
            ? 'Aula do $_rotuloArtigo'
            : pagina.titulo,
        subtitulo: 'Aula do artigo, ${widget.leiNome}',
        url: pagina.audioUrl,
        cor: corPrincipal,
        icone: Icons.school_outlined,
        rotuloArtigo: _rotuloArtigo,
      ),
    ));
  }

  Widget _esqueleto() {
    // Esqueleto no carregamento, sem spinner sozinho, regra
    // 599 de performance. Mesmo desenho da pagina pronta para
    // nao pular o layout quando o JSON chegar.
    Widget bloco(double altura) => Container(
          height: altura,
          decoration: BoxDecoration(
            color: corSuperficieLista,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: corBordaLista),
          ),
        );
    return ListView(
      key: const Key('aula-artigo-carregando'),
      padding: const EdgeInsets.fromLTRB(
          margemSeguranca, 20, margemSeguranca, 32),
      children: [
        bloco(28),
        const SizedBox(height: 14),
        bloco(180),
        const SizedBox(height: 14),
        bloco(120),
      ],
    );
  }

  Widget _vazio() {
    return Center(
      key: const Key('aula-artigo-vazia'),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.school_outlined,
                size: 44, color: corMutedTexto),
            const SizedBox(height: 16),
            Text(
              'Aula do $_rotuloArtigo em preparo',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w400,
                color: corTexto,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Esta aula ainda não entrou no acervo. '
              'Volte em breve, o conteúdo aparece aqui '
              'assim que for publicado.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w400,
                color: corMutedTexto,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _ouvirAulaInteira() {
    final audio = _aula?.audioUrl ?? '';
    if (audio.isEmpty) return;
    unawaited(PlayerGlobalVacatio.instancia.tocarFaixa(
      FaixaPlayerGlobal(
        id: 'aula-artigo:${widget.leiSlug}:${widget.artigoNumero}',
        titulo: (_aula?.titulo.isNotEmpty ?? false)
            ? _aula!.titulo
            : 'Aula do $_rotuloArtigo',
        subtitulo: 'Aula do artigo, ${widget.leiNome}',
        url: audio,
        cor: corPrincipal,
        icone: Icons.school_outlined,
        rotuloArtigo: _rotuloArtigo,
      ),
    ));
  }

  Widget _pagina(PaginaAulaArtigo pagina, int indice, int total) {
    return ListView(
      key: Key('aula-artigo-pagina-$indice'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          margemSeguranca, 20, margemSeguranca, 32),
      children: [
        Text(
          'Página ${indice + 1} de $total',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: corMutedTexto,
          ),
        ),
        if (pagina.titulo.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            pagina.titulo,
            style: const TextStyle(
              fontSize: 24,
              height: 1.25,
              fontWeight: FontWeight.w400,
              color: corTexto,
            ),
          ),
        ],
        if (indice == 0 && (_aula?.audioUrl.isNotEmpty ?? false)) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              key: const Key('aula-artigo-ouvir-inteira'),
              style: FilledButton.styleFrom(
                backgroundColor: corPrincipal,
                foregroundColor: Colors.white,
              ),
              onPressed: _ouvirAulaInteira,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Ouvir a aula inteira'),
            ),
          ),
        ],
        if (pagina.imagemUrl.isNotEmpty) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: ImagemConteudoRemoto(
                url: pagina.imagemUrl,
                fit: BoxFit.cover,
                cacheWidth: (MediaQuery.sizeOf(context).width *
                        MediaQuery.devicePixelRatioOf(context))
                    .round()
                    .clamp(720, 1600),
                semanticLabel: pagina.titulo.isEmpty
                    ? 'Imagem da aula do $_rotuloArtigo'
                    : pagina.titulo,
              ),
            ),
          ),
        ],
        if (pagina.destaque.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: corSuperficieLista,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: corBordaLista),
            ),
            child: SelectableText(
              pagina.destaque,
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
                fontWeight: FontWeight.w400,
                color: corTexto,
              ),
            ),
          ),
        ],
        if (pagina.texto.isNotEmpty) ...[
          const SizedBox(height: 16),
          SelectableText(
            pagina.texto,
            style: const TextStyle(
              fontSize: 17,
              height: 1.55,
              fontWeight: FontWeight.w400,
              color: corTexto,
            ),
          ),
        ],
        if (pagina.audioUrl.isNotEmpty) ...[
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              key: Key('aula-artigo-ouvir-$indice'),
              style: FilledButton.styleFrom(
                backgroundColor: corPrincipal,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _ouvirPagina(pagina),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Ouvir esta página'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _rodape(int total) {
    final ultima = _paginaAtual >= total - 1;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            margemSeguranca, 10, margemSeguranca, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : (_paginaAtual + 1) / total,
                minHeight: 6,
                backgroundColor: corSuperficieLista,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(corPrincipal),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('aula-artigo-anterior'),
                    onPressed: _paginaAtual == 0
                        ? null
                        : () => _irParaPagina(_paginaAtual - 1),
                    child: const Text('Anterior'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('aula-artigo-proxima'),
                    style: FilledButton.styleFrom(
                      backgroundColor: corPrincipal,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: ultima
                        ? () => Navigator.maybePop(context)
                        : () => _irParaPagina(_paginaAtual + 1),
                    child: Text(ultima ? 'Concluir aula' : 'Próxima'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aula = _aula;
    final total = aula?.paginas.length ?? 0;
    final titulo = (aula != null && aula.titulo.isNotEmpty)
        ? aula.titulo
        : 'Aula do $_rotuloArtigo';
    return Scaffold(
      backgroundColor: corFundo,
      appBar: AppBar(
        backgroundColor: corFundo,
        leadingWidth: Navigator.canPop(context)
            ? larguraLeadingBotaoVoltarEstudos
            : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        title: Text(
          titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w400,
            color: corTexto,
          ),
        ),
      ),
      body: _carregando
          ? _esqueleto()
          : (aula == null || !aula.temConteudo)
              ? _vazio()
              : PageView.builder(
                  key: const Key('aula-artigo-paginas'),
                  controller: _controladorPaginas,
                  itemCount: total,
                  onPageChanged: (pagina) =>
                      setState(() => _paginaAtual = pagina),
                  itemBuilder: (context, indice) =>
                      _pagina(aula.paginas[indice], indice, total),
                ),
      bottomNavigationBar:
          (!_carregando && aula != null && aula.temConteudo)
              ? _rodape(total)
              : null,
    );
  }
}
